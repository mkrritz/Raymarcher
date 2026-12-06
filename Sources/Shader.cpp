#include "pch.h"

#include "mkr/Shader.h"

ShaderConfig Programs[] = {
    { .vertex = "Quad.vs", .fragment = "DrawTexture.fs" },
    { .vertex = "QuadForRayMarching.vs", .fragment = "Raymarcher.fs" },
    { .compute = "View.cs" },
};

static_assert(sizeof(Programs) / sizeof(Programs[0]) == (size_t)Shaders::Count,
              "Mismatch between Programs and 'enum struct Shaders'.");
