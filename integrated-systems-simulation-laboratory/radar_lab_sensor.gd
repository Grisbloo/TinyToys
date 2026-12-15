extends Node
class_name RadarSensor
## Turns the scene into radar measurements. Displays read only from here;
## only this script is allowed to look at the true object positions.
##
## Scale: 1 scene unit = metres_per_unit metres. Angles are degrees,
## azimuth measured clockwise from north (-Z).

@export_group("Laboratory Components")
@export var radar_controller: RadarLabController
@export var observer_platform: RadarLabPlatform
@export var antenna_controller: RadarLabAntennaVisuals
@export var observation_objects: Node3D
@export var radar_environment: RadarLabEnvironment

@export_group("Scale")
@export var metres_per_unit: float = 100.0
@export var max_range: float = 20.0 # scene units

@export_group("Radar Parameters")
@export var carrier_ghz: float = 10.0
@export var reference_snr_db: float = 20.0 # 1 m^2 target at reference_range
@export var reference_range: float = 10.0
@export var false_alarm_probability: float = 1e-6
@export var beamwidth_deg: float = 4.0
@export var elevation_half_width_deg: float = 35.0
@export var minimum_range: float = 1.0 # pulse eclipsing, scene units
@export var minimum_velocity: float = 15.0 # m/s, Doppler clutter notch

@export_group("Scan")
@export var mechanical_rate_deg: float = 180.0
@export var electronic_rate_deg: float = 240.0
@export var electronic_limit_deg: float = 60.0
@export var array_boresight_deg: float = 0.0

const PLOT_LIFETIME := 3.0
const TRACK_REVISIT := 0.25
const MAX_TARGET_SPEED := 1.5 # units/s, association gate

var time: float = 0.0
var beam_azimuth: float = 0.0
var beam_elevation: float = 0.0
var plots: Array[Dictionary] = [] # raw detections
var tracks: Array[Dictionary] = [] # filtered tracks (TWS / STT)
var stt_track_id: int = -1

var _next_id: int = 1
var _previous: Dictionary = {} # instance id -> true position last frame
var _velocity: Dictionary = {} # instance id -> true velocity, units/s
var _revisit_timer: float = 0.0
var _revisit_index: int = 0
var _signature: String = ""


func _process(delta: float) -> void:
	if not is_instance_valid(radar_controller) or delta <= 0.0:
		return
	if not radar_controller.animation_enabled:
		return

	_check_reconfiguration()
	time += delta
	_update_truth(delta)

	if radar_controller.observation_mode == RadarLabController.ObservationMode.STT and can_track():
		_update_single_target(delta)
	else:
		stt_track_id = -1
		_update_scan(delta)

	_age_data()

	if is_instance_valid(antenna_controller):
		antenna_controller.set_beam(beam_azimuth, beam_elevation)


# ---------- configuration ----------

func _check_reconfiguration() -> void:
	# Measurements from a different radar setup are not carried over.
	var signature := "%d/%d/%d/%d" % [
		radar_controller.platform_type, radar_controller.antenna_architecture,
		radar_controller.waveform_type, radar_controller.observation_mode]
	if signature == _signature:
		return
	_signature = signature
	plots.clear()
	tracks.clear()
	stt_track_id = -1


func is_electronic() -> bool:
	return radar_controller.antenna_architecture != RadarLabController.AntennaArchitecture.MECHANICAL


func is_sector_limited() -> bool:
	return is_electronic() or radar_controller.platform_type == RadarLabController.PlatformType.AIRBORNE


func can_measure_range() -> bool:
	return radar_controller.waveform_type != RadarLabController.WaveformType.CONTINUOUS_WAVE


func can_measure_velocity() -> bool:
	return radar_controller.waveform_type != RadarLabController.WaveformType.PULSE


func can_track() -> bool:
	return can_measure_range() # unmodulated CW gives bearing and Doppler only


func get_origin() -> Vector3:
	var platform := observer_platform.get_active_platform()
	return platform.global_position + Vector3(0, 1.9 if platform == observer_platform.ground_station else 0.0, 0)


# ---------- scene truth ----------

func _objects() -> Array[RadarLabObject]:
	var result: Array[RadarLabObject] = []
	for child in observation_objects.get_children():
		if child is RadarLabObject:
			result.append(child)
	return result


func _update_truth(delta: float) -> void:
	for target in _objects():
		var id := target.get_instance_id()
		var position := target.global_position
		if _previous.has(id):
			_velocity[id] = (position - _previous[id]) / delta
		_previous[id] = position


func geometry_to(position: Vector3) -> Dictionary:
	var offset := position - get_origin()
	return {
		"range": offset.length(),
		"azimuth": fposmod(rad_to_deg(atan2(offset.x, -offset.z)), 360.0),
		"elevation": rad_to_deg(atan2(offset.y, Vector2(offset.x, offset.z).length())),
	}


# ---------- antenna ----------

func _elevation_setting() -> float:
	match radar_environment.current_geometry:
		RadarLabEnvironment.ObservationGeometry.LOOK_UP:
			return 25.0
		RadarLabEnvironment.ObservationGeometry.LOOK_DOWN:
			return -30.0
	return 0.0


func _within_sector(azimuth: float) -> bool:
	if not is_sector_limited():
		return true
	return absf(angle_difference_deg(array_boresight_deg, azimuth)) <= electronic_limit_deg


static func angle_difference_deg(from: float, to: float) -> float:
	return wrapf(to - from, -180.0, 180.0)


func _update_scan(delta: float) -> void:
	var rate := electronic_rate_deg if is_electronic() else mechanical_rate_deg
	var step := rate * delta
	var previous := beam_azimuth
	beam_elevation = _elevation_setting()

	if is_sector_limited():
		var width := 2.0 * electronic_limit_deg
		var start := array_boresight_deg - electronic_limit_deg
		var position := fposmod(previous - start, 360.0)
		if position > width:
			position = 0.0
		previous = start + position
		beam_azimuth = fposmod(start + fposmod(position + step, width), 360.0)
	else:
		beam_azimuth = fposmod(previous + step, 360.0)

	# A target gets one detection chance when the beam sweeps across it.
	for target in _objects():
		var geometry := geometry_to(target.global_position)
		var ahead := fposmod(geometry.azimuth - previous, 360.0)
		if ahead < step and _within_sector(geometry.azimuth):
			_dwell(target, geometry, beam_elevation)

	# Electronic beams can leave the search pattern to revisit tracks.
	if radar_controller.observation_mode == RadarLabController.ObservationMode.TWS and is_electronic():
		_revisit_timer += delta
		if _revisit_timer >= TRACK_REVISIT:
			_revisit_timer = 0.0
			_revisit_tracks()


func _revisit_tracks() -> void:
	var confirmed := tracks.filter(func(t): return t.confirmed)
	if confirmed.is_empty():
		return
	# Teaching simplification: PESA steers its one beam to one track per
	# interval; AESA forms enough beams to service every track.
	if radar_controller.antenna_architecture == RadarLabController.AntennaArchitecture.PESA:
		_revisit_index = (_revisit_index + 1) % confirmed.size()
		confirmed = [confirmed[_revisit_index]]
	for track in confirmed:
		_look_at(predict(track))


func _look_at(point: Vector2) -> void:
	var azimuth := fposmod(rad_to_deg(atan2(point.x, -point.y)), 360.0)
	if not _within_sector(azimuth):
		return
	for target in _objects():
		var geometry := geometry_to(target.global_position)
		if absf(angle_difference_deg(azimuth, geometry.azimuth)) <= beamwidth_deg * 0.5:
			# A tracking beam is steered in elevation onto the target.
			_dwell(target, geometry, geometry.elevation)


func _update_single_target(delta: float) -> void:
	var track := get_stt_track()
	if track.is_empty():
		# Acquire: keep searching until a track is confirmed.
		_update_scan(delta)
		for candidate in tracks:
			if candidate.confirmed:
				stt_track_id = candidate.id
				break
		return

	var point := predict(track)
	var wanted := fposmod(rad_to_deg(atan2(point.x, -point.y)), 360.0)
	if is_electronic():
		if _within_sector(wanted):
			beam_azimuth = wanted
	else:
		var turn := clampf(angle_difference_deg(beam_azimuth, wanted),
			-mechanical_rate_deg * delta, mechanical_rate_deg * delta)
		beam_azimuth = fposmod(beam_azimuth + turn, 360.0)

	_revisit_timer += delta
	if _revisit_timer >= 0.1:
		_revisit_timer = 0.0
		for target in _objects():
			var geometry := geometry_to(target.global_position)
			if absf(angle_difference_deg(beam_azimuth, geometry.azimuth)) <= beamwidth_deg * 0.5 \
					and _within_sector(geometry.azimuth):
				beam_elevation = geometry.elevation
				_dwell(target, geometry, beam_elevation, stt_track_id)


func select_next_track() -> void:
	var ids: Array = tracks.filter(func(t): return t.confirmed).map(func(t): return t.id)
	if ids.is_empty():
		return
	stt_track_id = ids[(ids.find(stt_track_id) + 1) % ids.size()]


func get_stt_track() -> Dictionary:
	for track in tracks:
		if track.id == stt_track_id:
			return track
	stt_track_id = -1
	return {}


# ---------- signal and detection ----------

## Signal-to-noise ratio (linear) from the radar equation: SNR ~ rcs / R^4.
func signal_to_noise(rcs: float, distance: float, azimuth: float) -> float:
	var snr := db_to_linear_power(reference_snr_db) * rcs
	snr *= pow(reference_range / maxf(distance, 0.1), 4.0)
	if radar_controller.antenna_architecture == RadarLabController.AntennaArchitecture.PESA:
		snr *= db_to_linear_power(-3.0) # feed and phase-shifter losses
	if is_electronic():
		# Projected aperture shrinks when steering away from boresight.
		var scan := deg_to_rad(angle_difference_deg(array_boresight_deg, azimuth))
		snr *= pow(maxf(cos(scan), 0.0), 3.0) # two-way
	return snr


## Surface clutter-to-noise ratio (linear) at this range.
func clutter_to_noise(distance: float, elevation: float) -> float:
	var level_db := 0.0
	match radar_environment.current_background:
		RadarLabEnvironment.BackgroundType.LAND:
			level_db = 25.0
		RadarLabEnvironment.BackgroundType.OCEAN:
			level_db = 18.0
		_:
			return 0.0
	if elevation > 10.0:
		return 0.0 # beam is above the surface
	if elevation < -10.0:
		level_db += 6.0
	return db_to_linear_power(level_db) * pow(reference_range / maxf(distance, 0.1), 3.0)


static func db_to_linear_power(value: float) -> float:
	return pow(10.0, value / 10.0)


func velocity_notch() -> float:
	match radar_environment.current_application:
		RadarLabEnvironment.ObservationApplication.GMTI:
			return minimum_velocity * 0.4 # slow ground movers
		RadarLabEnvironment.ObservationApplication.MARITIME:
			return minimum_velocity * 1.5 # moving sea surface
	return minimum_velocity


## Signal-to-(noise + clutter) after the waveform's processing; 0 = rejected.
func effective_snr(rcs: float, geometry: Dictionary, radial_velocity: float, beam_el: float) -> float:
	var distance: float = geometry.range
	if distance > max_range:
		return 0.0
	if absf(geometry.elevation - beam_el) > elevation_half_width_deg:
		return 0.0
	if radar_controller.waveform_type == RadarLabController.WaveformType.PULSE and distance < minimum_range:
		return 0.0 # echo returns while still transmitting

	var clutter := clutter_to_noise(distance, beam_el if beam_el < -10.0 else geometry.elevation)
	if can_measure_velocity():
		if absf(radial_velocity) < velocity_notch():
			return 0.0 # removed by the zero-Doppler filter
		clutter *= db_to_linear_power(-40.0) # clutter cancellation

	return signal_to_noise(rcs, distance, geometry.azimuth) / (1.0 + clutter)


## Swerling 1 (fluctuating target): Pd = Pfa ^ (1 / (1 + SNR)).
func detection_probability(snr: float) -> float:
	if snr <= 0.0:
		return 0.0
	return pow(false_alarm_probability, 1.0 / (1.0 + snr))


func radial_velocity_of(target: RadarLabObject) -> float:
	# Positive = closing. Metres per second.
	var line := (target.global_position - get_origin()).normalized()
	var velocity: Vector3 = _velocity.get(target.get_instance_id(), Vector3.ZERO)
	return -velocity.dot(line) * metres_per_unit


func _dwell(target: RadarLabObject, geometry: Dictionary, beam_el: float, track_id: int = -1) -> void:
	var velocity := radial_velocity_of(target)
	var snr := effective_snr(target.rcs_m2, geometry, velocity, beam_el)
	if randf() >= detection_probability(snr):
		return

	var azimuth := fposmod(geometry.azimuth + randfn(0.0, beamwidth_deg * 0.1), 360.0)
	var plot := {
		"time": time,
		"azimuth": azimuth,
		"range": maxf(geometry.range + randfn(0.0, 0.08), 0.0) if can_measure_range() else NAN,
		"velocity": velocity + randfn(0.0, 1.0) if can_measure_velocity() else NAN,
		"snr_db": 10.0 * log(snr) / log(10.0),
	}
	plots.append(plot)

	if can_track() and radar_controller.observation_mode != RadarLabController.ObservationMode.SRC:
		_update_tracks(plot, track_id)


# ---------- tracking ----------

static func to_point(azimuth: float, distance: float) -> Vector2:
	var angle := deg_to_rad(azimuth)
	return Vector2(sin(angle), -cos(angle)) * distance


func predict(track: Dictionary) -> Vector2:
	return track.position + track.velocity * (time - track.time)


func _scan_period() -> float:
	if is_sector_limited():
		return 2.0 * electronic_limit_deg / (electronic_rate_deg if is_electronic() else mechanical_rate_deg)
	return 360.0 / mechanical_rate_deg


func _update_tracks(plot: Dictionary, forced_id: int) -> void:
	# Tracks are built from measurements only, never from object identity.
	var measured := to_point(plot.azimuth, plot.range)
	var best: Dictionary = {}
	var best_distance := INF

	for track in tracks:
		if forced_id != -1 and track.id != forced_id:
			continue
		var gap: float = time - track.time
		var gate := 0.6 + (MAX_TARGET_SPEED if track.hits < 2 else MAX_TARGET_SPEED * 0.5) * gap
		var distance := measured.distance_to(predict(track))
		if distance < gate and distance < best_distance:
			best = track
			best_distance = distance

	if best.is_empty():
		if forced_id != -1:
			return
		tracks.append({"id": _next_id, "position": measured, "velocity": Vector2.ZERO,
			"time": time, "hits": 1, "confirmed": false})
		_next_id += 1
		return

	var dt: float = time - best.time
	if dt < 0.02:
		return
	var predicted := predict(best)
	var residual := measured - predicted
	if best.hits == 1:
		best.velocity = (measured - best.position) / dt
		best.position = measured
	else:
		best.position = predicted + residual * 0.7 # alpha-beta filter
		best.velocity += residual * (0.4 / maxf(dt, 0.1))
	best.time = time
	best.hits += 1
	best.confirmed = best.hits >= 3


func _age_data() -> void:
	plots = plots.filter(func(p): return time - p.time < PLOT_LIFETIME)
	var coast := _scan_period() * 2.5
	tracks = tracks.filter(func(t): return time - t.time < coast)


# ---------- A-scope ----------

## Received power in dB over noise, along the current beam, one value per bin.
func range_profile(bins: int) -> PackedFloat32Array:
	var power := PackedFloat32Array()
	power.resize(bins)
	for i in bins:
		var distance := max_range * (i + 0.5) / bins
		var level := -log(maxf(randf(), 1e-6)) # receiver noise
		if not can_measure_velocity():
			level += clutter_to_noise(distance, beam_elevation) * -log(maxf(randf(), 1e-6))
		power[i] = level

	for target in _objects():
		var geometry := geometry_to(target.global_position)
		if absf(angle_difference_deg(beam_azimuth, geometry.azimuth)) > beamwidth_deg * 0.5:
			continue
		if not _within_sector(geometry.azimuth):
			continue
		var bin := int(geometry.range / max_range * bins)
		if bin >= 0 and bin < bins:
			power[bin] += effective_snr(target.rcs_m2, geometry, radial_velocity_of(target), beam_elevation)

	for i in bins:
		power[i] = 10.0 * log(maxf(power[i], 0.1)) / log(10.0)
	return power
