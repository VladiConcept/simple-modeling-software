package sms

import "core:math"
import la "core:math/linalg"

Camera :: struct {
	position: la.Vector3f32,
	look, front, right, up: la.Vector3f32,
	yaw, pitch: f32,
}

camera_update_vectors :: proc(camera: ^Camera) {
	yaw_rad   := math.to_radians(camera.yaw)
	pitch_rad := math.to_radians(camera.pitch)

	camera.look = la.normalize(la.Vector3f32 {
		math.cos(yaw_rad) * math.cos(pitch_rad),
		math.sin(pitch_rad),
		math.sin(yaw_rad) * math.cos(pitch_rad),
	})

	camera.right = la.normalize(la.cross(camera.look, camera.up))
	camera.front = la.normalize(la.cross(camera.up, camera.right))
}
