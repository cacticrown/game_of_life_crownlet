const std = @import("std");
const crown = @import("crownlet");

const grid_width = 128;
const grid_height = 72;
const cell_size = 6;

const step_seconds: f32 = 0.1;

const cell_png = @embedFile("cell.png");

const Game = struct {
    cells: [grid_height][grid_width]bool = undefined,
    new_cells: [grid_height][grid_width]bool = undefined,
    cell: crown.graphics.Texture = undefined,
    timer: f32 = 0,
    steps: u32 = 0,
    seed_counter: u64 = 1,
    paused: bool = false,

    fn randomize(self: *Game) void {
        var prng = std.Random.DefaultPrng.init(self.seed_counter);
        self.seed_counter += 1;
        const rng = prng.random();
        for (&self.cells) |*row| {
            for (row) |*cell| {
                cell.* = rng.intRangeLessThan(u8, 0, 100) < 30;
            }
        }
        self.steps = 0;
    }

    fn clear(self: *Game) void {
        for (&self.cells) |*row| {
            for (row) |*cell| {
                cell.* = false;
            }
        }

        for (&self.new_cells) |*row| {
            for (row) |*cell| {
                cell.* = false;
            }
        }

        self.steps = 0;
    }

    fn neighborsAmount(self: *const Game, x: usize, y: usize) u8 {
        var neighbor_count: u8 = 0;

        var row_offset: usize = 0;
        while (row_offset < 3) : (row_offset += 1) {
            var column_offset: usize = 0;
            while (column_offset < 3) : (column_offset += 1) {
                if (column_offset == 1 and row_offset == 1) {
                    continue;
                }

                // wrap around the edges
                const neighbor_x = (x + grid_width + column_offset - 1) % grid_width;
                const neighbor_y = (y + grid_height + row_offset - 1) % grid_height;

                if (self.cells[neighbor_y][neighbor_x]) {
                    neighbor_count += 1;
                }
            }
        }

        return neighbor_count;
    }

    fn step(self: *Game) void {
        if (self.paused) {
            return;
        }

        for (0..grid_height) |y| {
            for (0..grid_width) |x| {
                const n = self.neighborsAmount(x, y);
                self.new_cells[y][x] = if (self.cells[y][x]) (n == 2 or n == 3) else (n == 3);
            }
        }
        self.cells = self.new_cells;
        self.steps += 1;
    }
};

fn init(game: *Game) !void {
    game.cell = try crown.graphics.loadTextureFromBytes(cell_png);
    game.randomize();
}

fn update(game: *Game, delta_time: f32) !void {
    game.timer += delta_time;
    while (game.timer >= step_seconds) {
        game.timer -= step_seconds;
        game.step();
    }

    if (crown.input.keyboard.keyJustPressed(.space)) {
        game.paused = !game.paused;
    }

    if (crown.input.keyboard.keyJustPressed(.r)) {
        game.randomize();
    }

    if (crown.input.keyboard.keyJustPressed(.c)) {
        game.clear();
    }

    const cell_x = @as(usize, @intFromFloat(crown.input.mouse.x)) / cell_size;
    const cell_y = @as(usize, @intFromFloat(crown.input.mouse.y)) / cell_size;

    if (cell_x < grid_width and cell_y < grid_height) {
        if (crown.input.mouse.buttonPressed(.left)) {
            game.cells[cell_y][cell_x] = true;
        }

        if (crown.input.mouse.buttonPressed(.right)) {
            game.cells[cell_y][cell_x] = false;
        }
    }
}

fn draw(game: *Game) !void {
    try crown.graphics.begin(.{
        .texture_filter = .nearest,
    });
    try crown.graphics.clear(.{ .r = 15, .g = 15, .b = 20, .a = 255 });

    for (0..grid_height) |y| {
        for (0..grid_width) |x| {
            if (game.cells[y][x]) {
                try crown.graphics.drawTexture(game.cell, .{
                    .x = @floatFromInt(x * cell_size),
                    .y = @floatFromInt(y * cell_size),
                });
            }
        }
    }

    try crown.graphics.end();
}

fn shutdown(game: *Game) !void {
    game.cell.deinit();
}

pub fn main() !void {
    var game = Game{};
    try crown.run(&game, .{
        .init = &init,
        .update = &update,
        .draw = &draw,
        .shutdown = &shutdown,
        .width = grid_width * cell_size,
        .height = grid_height * cell_size,
        .window_title = "Game of Life",
    });
}
