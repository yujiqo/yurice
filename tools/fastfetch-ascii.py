import sys

import numpy as np
from PIL import Image, ImageFilter

source, target = sys.argv[1], sys.argv[2]

frames = 120
columns = 32
rows = 16
cell_width = 4
cell_height = 8
ramp = " .,-~:;=!*#$@"
half_depth = 0.07
eye_distance = 7.0
steps = 48

image = Image.open(source).convert("RGBA")
texture_size = image.width
rgba = np.asarray(image).astype(np.float32) / 255.0
color = rgba[..., :3]

solid = rgba[..., 3] > 0.5
grow = Image.fromarray((solid * 255).astype(np.uint8))
smooth = np.asarray(grow.filter(ImageFilter.GaussianBlur(2))).astype(np.float32) / 255.0
grad_row, grad_col = np.gradient(smooth)

edge_color = np.asarray(
    Image.fromarray((color * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
).astype(np.float32) / 255.0
edge_color = np.where(solid[..., None], color, edge_color)

opaque = color[solid]
palette = opaque[np.random.default_rng(0).choice(len(opaque), 2, replace=False)]
for _ in range(20):
    nearest = np.argmin(((opaque[:, None] - palette[None]) ** 2).sum(-1), axis=1)
    palette = np.array([opaque[nearest == k].mean(0) if (nearest == k).any() else palette[k] for k in range(2)])
if np.abs(palette[0] - palette[1]).max() < 0.08:
    palette = palette[:1]

lamp = np.array([-2.0, 2.5, 3.0])


def texel(x, y):
    col = np.clip(((x + 1) * 0.5 * texture_size).astype(int), 0, texture_size - 1)
    row = np.clip(((1 - y) * 0.5 * texture_size).astype(int), 0, texture_size - 1)
    return row, col


def inside(points):
    x, y, z = points
    row, col = texel(x, y)
    return (np.abs(z) <= half_depth) & (np.abs(x) <= 1) & (np.abs(y) <= 1) & solid[row, col]


def rotation(angle):
    c, s = np.cos(angle), np.sin(angle)
    around_y = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    around_x = np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
    return around_x @ around_y


pixels = columns * cell_width
solid_rows, solid_cols = np.nonzero(solid)
radius = np.sqrt(((solid_cols + 0.5) / texture_size * 2 - 1) ** 2 + ((solid_rows + 0.5) / texture_size * 2 - 1) ** 2).max()
field = np.hypot(radius, half_depth) * eye_distance / (eye_distance - np.hypot(radius, half_depth)) * 1.02
axis = (np.arange(pixels) + 0.5) / pixels * 2 - 1
screen_x, screen_y = np.meshgrid(axis * field, -axis * field)
eye = np.array([0.0, 0.0, eye_distance])
directions = np.stack([screen_x, screen_y, np.full_like(screen_x, -eye_distance)])
directions /= np.linalg.norm(directions, axis=0)

bounds = np.array([1.0, 1.0, half_depth])[:, None, None]

rendered = []
for index in range(frames):
    world = rotation(2 * np.pi * index / frames)
    to_object = world.T
    origin = (to_object @ eye)[:, None, None] * np.ones_like(screen_x)
    direction = np.einsum("ij,jhw->ihw", to_object, directions)

    safe = np.where(np.abs(direction) < 1e-9, 1e-9, direction)
    near = (-bounds - origin) / safe
    far = (bounds - origin) / safe
    t_enter_axis = np.minimum(near, far)
    t_exit_axis = np.maximum(near, far)
    t_enter = t_enter_axis.max(axis=0)
    t_exit = t_exit_axis.min(axis=0)
    hits_box = t_exit > t_enter
    entered_on_face = t_enter_axis.argmax(axis=0) == 2

    hit = np.zeros(screen_x.shape, bool)
    hit_t = np.zeros(screen_x.shape, np.float32)
    first_sample = np.zeros(screen_x.shape, bool)
    step_length = (t_exit - t_enter) / steps
    for step in range(steps):
        t = t_enter + step_length * step + 1e-5
        found = hits_box & ~hit & inside(origin + direction * t)
        hit_t = np.where(found, t, hit_t)
        if step == 0:
            first_sample = found
        hit |= found

    refine = hit & ~first_sample
    low, high = hit_t - step_length, hit_t
    for _ in range(6):
        middle = (low + high) / 2
        solid_middle = inside(origin + direction * middle)
        high = np.where(refine & solid_middle, middle, high)
        low = np.where(refine & ~solid_middle, middle, low)
    hit_t = np.where(refine, high, hit_t)

    point = origin + direction * hit_t
    row, col = texel(point[0], point[1])
    on_face = first_sample & entered_on_face

    side_normal = np.stack([-grad_col[row, col], grad_row[row, col], np.zeros_like(hit_t)])
    side_normal /= np.maximum(np.linalg.norm(side_normal, axis=0), 1e-6)
    face_normal = np.stack(
        [np.zeros_like(hit_t), np.zeros_like(hit_t), np.sign(point[2]) + (point[2] == 0)]
    )
    normal = np.where(on_face, face_normal, side_normal)
    normal = np.einsum("ij,jhw->ihw", world, normal)

    base = np.where(on_face[..., None], color[row, col], edge_color[row, col])
    group = np.argmin(((base[..., None, :] - palette) ** 2).sum(-1), axis=-1) * 2 + ~on_face
    world_point = eye[:, None, None] + directions * hit_t
    to_light = lamp[:, None, None] - world_point
    to_light /= np.linalg.norm(to_light, axis=0)
    to_eye = -directions
    halfway = to_light + to_eye
    halfway /= np.linalg.norm(halfway, axis=0)
    diffuse = np.clip((to_light * normal).sum(0), 0, 1)
    specular = np.clip((halfway * normal).sum(0), 0, 1) ** 12
    value = np.where(hit, 0.1 + 0.7 * diffuse + 0.6 * specular, 0)

    cells = value.reshape(rows, cell_height, columns, cell_width).mean(axis=(1, 3))
    groups = np.where(hit, group, -1).reshape(rows, cell_height, columns, cell_width)
    groups = groups.transpose(0, 2, 1, 3).reshape(rows, columns, -1)

    lines = []
    current = None
    for cell_row in range(rows):
        line = ""
        for cell_col in range(columns):
            level = min(int(cells[cell_row, cell_col] * (len(ramp) - 1) + 0.5), len(ramp) - 1)
            char = ramp[level]
            if char != " ":
                cell_groups = groups[cell_row, cell_col]
                counts = np.bincount(cell_groups[cell_groups >= 0], minlength=2 * len(palette))
                chosen = counts.argmax()
                if chosen != current:
                    rgb = palette[chosen // 2] * (0.75 if chosen % 2 else 1.0)
                    line += "\033[38;2;%d;%d;%dm" % tuple((rgb * 255).round())
                    current = chosen
            line += char
        lines.append(line)
    rendered.append("\033[1E".join(lines) + "\033[m")

with open(target, "w") as out:
    out.write("\n".join(rendered) + "\n")
