package main

import rl "vendor:raylib"

@(private="file")
camera := rl.Camera3D {
	position = {},
	target = { 0.0, 0.0, -1.0 },
	up = { 0.0, 1.0, 0.0 },
	fovy = 90.0,
	projection = .PERSPECTIVE,
}

main :: proc() {
	rl.SetConfigFlags({ .VSYNC_HINT })
	rl.InitWindow(1920 / 2, 1080 / 2, "Simple Modeling Software")
	defer rl.CloseWindow()

	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
			rl.ClearBackground(rl.BLACK)

			rl.BeginMode3D(camera)
				rl.DrawCubeV({ 0.0, 0.0, -3.0 }, { 1.0, 1.0, 1.0 }, rl.RED)
			rl.EndMode3D()
		rl.EndDrawing()
	}
}

tick :: proc() {

}

render :: proc() {

}
