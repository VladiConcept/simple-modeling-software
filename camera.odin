package sms

import "core:math"

import rl "vendor:raylib"

Camera :: struct {
	using rl_camera: rl.Camera,
	yaw, pitch: f32,
	look, front, right: rl.Vector3,
}

camera_update_vectors :: proc(camera: ^Camera) {
	yaw_rad   := math.to_radians(camera.yaw)
	pitch_rad := math.to_radians(camera.pitch)

	camera.look = rl.Vector3Normalize({
		math.cos(yaw_rad) * math.cos(pitch_rad),
		math.sin(pitch_rad),
		math.sin(yaw_rad) * math.cos(pitch_rad),
	})

	camera.right = rl.Vector3Normalize(rl.Vector3CrossProduct(camera.look, camera.up))
	camera.front = rl.Vector3Normalize(rl.Vector3CrossProduct(camera.up, camera.up))

	camera.target = camera.position + camera.look
}
