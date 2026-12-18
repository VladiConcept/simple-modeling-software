# Simple Modeling Software
A simple, unfinished 3D modeling software programmed in Odin.

The purpose of this is to offer a dead-simple way to create and render 3D models similar to OpenGL's 1.0 immediate mode API.\
You can export the vertex data to a json or a txt file using the commands specified bellow.\
Exporting to .gltf or .glb is not yet supported.

## Getting started
This project was programmed in Odin so in order to build it you need the Odin compiler which can be downloaded from [here](https://odin-lang.org/docs/install/).\
To build the project you can use the following commands in the root directory:

```
mkdir build
odin build . -out=build/sms
```

On Linux, you can also run build.sh which does the same thing.

The executable will be inside the build directory. To parse and render the example model you can run:

```
./build/sms test.txt
```

Or if you want to use your own file:

```
./build/sms <path_to_your_file>
```

You can export the vertex data from test.txt to a json file like this:

```
./build/sms test.txt -json data.json
```

You can export the vertex data from test.txt to a text file like this:

```
./build/sms test.txt -text data.txt
```

Or if you want to add 'f' suffixes:

```
./build/sms test.txt -textc data.txt
```

This will open a window where the example model will be rendered using Sokol.\
You can look around by moving your cursor and you can also move the camera by pressing WASD.\
Press ESC to pause and free your cursor and left click when paused to resume.

## Overview
As I said before, the way models are represented is similar to immediate mode OpenGL.\
You can take a look at test.txt to see an example. Note that space, comma and newline characters are currenly ignored by the parser (except for the error messages) so
separating parameters with commas is optional and it doesn't matter how many spaces are between two keywords/parameters as long as there is at least one space or newline character.

The file you want to parse must start by mentioning the projection you want to use for viewing the model. This can be set to 'ortho' or 'persp' for orthographic or perspective projection respectively.

After that you can define vertices like this:

```
vertex x, y, z
```

Node that commas can be omitted.

The color white is used by default if no color is defined. To define a color:

```
color r, g, b, a
```

Note that the parameters are interpreted as 32-bit floats and must be in the range [0, 1.0].

The defined color carries on to the following vertices so if you write something like this:

```
color 0.0, 1.0, 0.0, 1.0

vertex -0.5, -0.5, 0.0
vertex  0.5, -0.5, 0.0
vertex  0.5,  0.5, 0.0
```

all the vertices will have the color red and a red triangle will be rendered.

You can write a comment like this:

```
// this is a comment

color 0.0, 1.0, 0.0, 1.0 // this is green
```

To define texture coordinates for a vertex write:

```
texcoord x, y
```

Like colors, texture coordinates persist and are used for all the following vertices until set to another value.\
Also note that the bottom-left corner's and the top-right corner's coordinates are (0.0, 0.0) and (1.0, 1.0) respectively.

To use a texture you have to load it, give it a name and then bind it.

```
// load texture and name it 'smiley'
texture smiley, resources/textures/smiley.png

// bind the smiley texture
set_texture smiley
```

A default texture that contains a single white pixel is provided by default. It's helpful if you want to stop using a texture and use a color instead.\
This texture is called 'none' so you can basically unbind the current texture by writing:

```
// here none is a predefined texture
set_texture none
```

Using a color while using a texture will give that texture a tint by multiplying each sampled color from the texture with the set color.

Some vertex positions might be inconvenient to write directly by hand. You may use a transform matrix to translate, scale and/or rotate vertices:

```
matrix_begin // begin matrix operations and set current matrix to identity 4x4 matrix

translate 1.0, 2.0, 3.0 // translate
uniform_scale 2.0       // scale uniformly on all base axis
scale 0.4, 2.0, 1.5     // scale nonuniformly
rotate_x 15.0           // rotate 15 degrees along the x axis
rotate_y 120.0          // rotate 120 degrees along the y axis
rotate_z 90.0           // rotate 90 degrees along the z axis

matrix_end // end matrix operations
```

Note that the code in the previous example might not do what you would expect since matrix order matters.\
Usually you would scale, translate and then rotate but technically any order produces a valid transform matrix.

You can take a look at test.txt to get an idea how all of this works!

This is an unfinished project so some things will be added/changed.
