extends RefCounted
class_name TarkamCharacterMaterials

# Deterministic, runtime-generated fabric texture. No external asset dependency.
static func fabric(tint: Color, pattern: int = 0) -> StandardMaterial3D:
    var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
    for y in range(64):
        for x in range(64):
            var weave := 0.94 + (0.035 if x % 4 == 0 else 0.0) + (0.025 if y % 4 == 0 else 0.0)
            var stripe := 1.0
            if pattern == 0:
                stripe = 0.78 if (x % 24) < 3 else 1.0
            elif pattern == 1:
                stripe = 0.88 if (y % 16) < 2 else 1.0
            elif pattern == 2:
                stripe = 0.92 if ((x + y) % 12) < 2 else 1.0
            var shade := weave * stripe
            image.set_pixel(x, y, Color(
                clampf(tint.r * shade, 0.0, 1.0),
                clampf(tint.g * shade, 0.0, 1.0),
                clampf(tint.b * shade, 0.0, 1.0),
                1.0
            ))
    var texture := ImageTexture.create_from_image(image)
    texture.resource_name = "TarkamFabric_%s_%d" % [tint.to_html(false), pattern]
    var material := StandardMaterial3D.new()
    material.albedo_texture = texture
    material.roughness = 0.94
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    material.uv1_scale = Vector3(2.0, 2.0, 1.0)
    return material
