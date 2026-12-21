local M = {}

M.GRAVITY = 9.81
M.WIND_DRIFT_COEFF = 0.35

M.WIND_PRESETS = {
	{ label = "VARIABLE",    mode = "variable", x =  0.0, z =  0.0 },
	{ label = "CALM",        mode = "calm",     x =  0.0, z =  0.0 },
	{ label = "LIGHT ->",    mode = "gust",     x =  3.5, z =  0.0 },
	{ label = "MODERATE ->", mode = "gust",     x =  7.5, z =  0.0 },
	{ label = "STRONG <-",   mode = "gust",     x = -11.5, z = 0.0 },
	{ label = "QUARTERING",  mode = "gust",     x =  6.5, z = -6.5 },
}
M.wind_idx = 1 -- Default: Variable wind with gusts
M.wind_time = 0.0
M.live_wind_x = 4.0
M.live_wind_z = 0.0

function M.update_wind(dt)
	M.wind_time = M.wind_time + dt
	local t = M.wind_time
	local p = M.WIND_PRESETS[M.wind_idx]

	if p.mode == "calm" then
		M.live_wind_x = 0.0
		M.live_wind_z = 0.0
	elseif p.mode == "variable" then
		-- Smoothly varying wind speed (1..13 m/s) and shifting direction
		local spd = 6.5 + 4.2 * math.sin(t * 0.31) + 2.3 * math.sin(t * 0.79 + 1.1)
		spd = math.max(0.5, spd)
		local angle = 0.45 * math.sin(t * 0.17) + 0.30 * math.cos(t * 0.41)
		local sign = (math.sin(t * 0.11) >= -0.25) and 1.0 or -1.0
		M.live_wind_x = sign * spd * math.cos(angle)
		M.live_wind_z = spd * math.sin(angle)
	else
		-- Base preset with +/- 30% natural gusts
		local gust = 1.0 + 0.22 * math.sin(t * 0.53) + 0.10 * math.sin(t * 1.17)
		M.live_wind_x = p.x * gust
		M.live_wind_z = p.z * gust
	end
end

function M.get_wind()
	local p = M.WIND_PRESETS[M.wind_idx]
	local spd = math.sqrt(M.live_wind_x * M.live_wind_x + M.live_wind_z * M.live_wind_z)
	local dir_arrow = ""
	if spd >= 0.4 then
		if math.abs(M.live_wind_x) >= math.abs(M.live_wind_z) * 0.6 then
			dir_arrow = (M.live_wind_x >= 0) and " ->" or " <-"
		else
			dir_arrow = (M.live_wind_z < 0) and " ^" or " v"
		end
	end
	local label = string.format("%s%s (%.1f m/s)", p.label, dir_arrow, spd)
	return M.live_wind_x, M.live_wind_z, spd, label
end

M.GROUND_BOUNDS = {
	min_x = -80.0,
	max_x =  80.0,
	min_z = -1150.0,
	max_z =  40.0,
	y     =  0.0
}

-- Solid urban blocks (buildings, window frames, parapets, street cover)
-- Each block: { cx, cy, cz, sx, sy, sz, r, g, b }
M.BLOCKS = {}
M.ENEMIES = {}
M.level = 1
M.player_has_fired = false
M.level_just_started = false
M.level_cleared = false
M.level_banner = ""
M.stats = {
	shots_fired = 0,
	hits = 0,
	headshots = 0,
	total_hit_dist = 0.0,
	longest_headshot = 0.0,
	level_time = 0.0,
	decoys_hit = 0,
}

function M.reset_stats()
	M.stats.shots_fired = 0
	M.stats.hits = 0
	M.stats.headshots = 0
	M.stats.bullseyes = 0
	M.stats.points = 0
	M.stats.total_hit_dist = 0.0
	M.stats.longest_headshot = 0.0
	M.stats.level_time = 0.0
	M.stats.decoys_hit = 0
end

local function add_block(cx, cy, cz, sx, sy, sz, r, g, b)
	table.insert(M.BLOCKS, {
		cx = cx, cy = cy, cz = cz,
		sx = sx, sy = sy, sz = sz,
		r = r or 0.55, g = g or 0.57, b = b or 0.60,
	})
end

-- Builds a multi-story building with a sniper window opening on its +Z front face.
-- Enemy hides inside behind the left/right front wall and peeks into the window.
local function add_window_building(cx, cz, w, d, h, win_bottom_y, win_w, win_h, col)
	local r, g, b = col[1], col[2], col[3]
	local wall_t = 0.6
	local front_z = cz + d * 0.5 - wall_t * 0.5

	-- Back & side solid core behind the front room (leaves a clean recessed dark room, zero Z-fighting)
	local room_d = math.min(3.0, d * 0.4)
	local core_d = d - room_d - 0.4
	if core_d > 0.5 then
		add_block(cx, h * 0.5, cz - room_d * 0.5 - 0.4, w - 0.2, h, core_d, r * 0.22, g * 0.22, b * 0.24)
	end
	-- Side walls of front room (recessed strictly behind front_z so they never Z-fight the facade)
	local side_d = math.max(0.4, room_d - wall_t)
	local side_z = front_z - wall_t * 0.5 - side_d * 0.5
	add_block(cx - w * 0.5 + wall_t * 0.5, h * 0.5, side_z, wall_t, h, side_d, r * 0.28, g * 0.28, b * 0.30)
	add_block(cx + w * 0.5 - wall_t * 0.5, h * 0.5, side_z, wall_t, h, side_d, r * 0.28, g * 0.28, b * 0.30)
	-- Interior floor under enemy (recessed strictly behind front wall)
	if win_bottom_y > 0.3 then
		add_block(cx, (win_bottom_y - 0.9) * 0.5, side_z, w - wall_t * 2, math.max(0.2, win_bottom_y - 0.9), side_d, r * 0.25, g * 0.25, b * 0.27)
	end

	-- Front wall below window (sill)
	if win_bottom_y > 0.1 then
		add_block(cx, win_bottom_y * 0.5, front_z, w, win_bottom_y, wall_t, r, g, b)
	end
	-- Front wall above window (lintel + upper stories)
	local win_top_y = win_bottom_y + win_h
	if h > win_top_y + 0.1 then
		local top_h = h - win_top_y
		add_block(cx, win_top_y + top_h * 0.5, front_z, w, top_h, wall_t, r, g, b)
	end
	-- Left & right front wall piers beside window
	local pier_w = (w - win_w) * 0.5
	if pier_w > 0.1 then
		add_block(cx - w * 0.5 + pier_w * 0.5, win_bottom_y + win_h * 0.5, front_z, pier_w, win_h, wall_t, r * 0.95, g * 0.95, b * 0.95)
		add_block(cx + w * 0.5 - pier_w * 0.5, win_bottom_y + win_h * 0.5, front_z, pier_w, win_h, wall_t, r * 0.95, g * 0.95, b * 0.95)
	end
end

-- Builds a rooftop sniper building with a partial parapet wall on +Z
local function add_rooftop_building(cx, cz, w, d, h, gap_offset_x, gap_w, col)
	local r, g, b = col[1], col[2], col[3]
	add_block(cx, h * 0.5, cz, w, h, d, r, g, b)
	local para_h = 1.65
	local para_t = 0.45
	local front_z = cz + d * 0.5 - para_t * 0.5
	local left_w = (w * 0.5 + gap_offset_x) - gap_w * 0.5
	local right_w = w - left_w - gap_w
	if left_w > 0.2 then
		add_block(cx - w * 0.5 + left_w * 0.5, h + para_h * 0.5, front_z, left_w, para_h, para_t, r * 0.85, g * 0.85, b * 0.85)
	end
	if right_w > 0.2 then
		add_block(cx + w * 0.5 - right_w * 0.5, h + para_h * 0.5, front_z, right_w, para_h, para_t, r * 0.85, g * 0.85, b * 0.85)
	end
end

M.TREES = {}

local function add_tree(cx, cz, trunk_h, trunk_w, canopy_s, shade)
	table.insert(M.TREES, {
		cx = cx, cz = cz,
		trunk_h = trunk_h,
		trunk_w = trunk_w,
		canopy_s = canopy_s,
		shade = shade or 1.0,
	})
end

M.DISTANCE_LABELS = {}

local function build_level_1()
	M.DISTANCE_LABELS = {}
	-- Firing line concrete cover barriers (same position so player bounds match)
	add_block(-2.5, 0.625, -5.0, 3.2, 1.25, 0.6, 0.48, 0.50, 0.52)
	add_block( 2.5, 0.625, -5.0, 3.2, 1.25, 0.6, 0.48, 0.50, 0.52)

	-- Firing line wooden shelter / canopy overhead
	add_block(-6.2, 1.75, -1.5, 0.32, 3.5, 0.32, 0.32, 0.24, 0.16)
	add_block( 6.2, 1.75, -1.5, 0.32, 3.5, 0.32, 0.32, 0.24, 0.16)
	add_block(-6.2, 1.75,  4.0, 0.32, 3.5, 0.32, 0.32, 0.24, 0.16)
	add_block( 6.2, 1.75,  4.0, 0.32, 3.5, 0.32, 0.32, 0.24, 0.16)
	add_block( 0.0, 3.60,  1.25, 13.4, 0.22, 6.6, 0.36, 0.27, 0.18)

	-- Side ammo crates / shooting benches flanking the firing line
	add_block(-5.2, 0.38, -2.5, 1.2, 0.76, 1.8, 0.30, 0.34, 0.22)
	add_block( 5.2, 0.38, -2.5, 1.2, 0.76, 1.8, 0.30, 0.34, 0.22)
	add_block(-5.0, 0.90, -2.2, 0.65, 0.32, 0.45, 0.26, 0.30, 0.18)

	-- Gravel center track leading downrange
	-- Center dirt path is now rendered directly by the terrain3d shader (no flat slab)

	-- Shooting range backstop berms along the sides and far end
	add_block(-28.0, 2.5, -500.0, 4.0, 5.0, 1020.0, 0.42, 0.36, 0.28)
	add_block( 28.0, 2.5, -500.0, 4.0, 5.0, 1020.0, 0.42, 0.36, 0.28)
	add_block(  0.0, 7.0, -960.0, 64.0, 14.0, 10.0, 0.38, 0.32, 0.24)

	-- Distance marker posts (red/white range poles) along both sidelines, lifted above hills
	M.SIGN_COLLIDERS = {}
	local marker_dists = { 50, 100, 200, 350, 500, 700, 900 }
	for _, d in ipairs(marker_dists) do
		local z = -d
		local sign_y = M.get_terrain_y(23.5, z) + 2.1 + d * 0.0065
		local post_h = sign_y - 0.375
		-- Left & right marker posts (textured signs spawned by range_builder.script)
		add_block(-23.5, post_h * 0.5, z, 0.22, post_h, 0.22, 0.85, 0.85, 0.82)
		add_block( 23.5, post_h * 0.5, z, 0.22, post_h, 0.22, 0.85, 0.85, 0.82)
		-- Invisible collision boxes matching the single-surface quad signs
		table.insert(M.SIGN_COLLIDERS, { cx = -23.5, cy = sign_y, cz = z, sx = 1.4, sy = 0.75, sz = 0.12 })
		table.insert(M.SIGN_COLLIDERS, { cx =  23.5, cy = sign_y, cz = z, sx = 1.4, sy = 0.75, sz = 0.12 })
	end

	-- Pine tree line framing the outer mountain valley behind the side berms
	math.randomseed(9001)
	for i = 1, 70 do
		local side = (i % 2 == 0) and 1.0 or -1.0
		local x = side * (33.0 + math.random() * 28.0)
		local z = -20.0 - math.random() * 940.0
		local trunk_h = 5.0 + math.random() * 7.0
		local trunk_w = 0.65 + math.random() * 0.60
		local canopy_s = 4.0 + math.random() * 4.5
		local shade = 0.80 + math.random() * 0.38
		add_tree(x, z, trunk_h, trunk_w, canopy_s, shade)
	end

	-- Distant mountain ridges behind the backstop
	add_block(-38.0, 14.0, -1010.0, 52.0, 28.0, 30.0, 0.28, 0.34, 0.30)
	add_block(  0.0, 18.0, -1030.0, 76.0, 36.0, 34.0, 0.26, 0.31, 0.29)
	add_block( 40.0, 15.0, -1015.0, 50.0, 30.0, 30.0, 0.29, 0.35, 0.31)

	-- Separate hill domes removed (replaced by clean ground plane for now)
	M.HILLS = {}

	-- Dense grass tufts scattered across the range field (wind indicators)
	M.GRASS = {}
	math.randomseed(777)
	for i = 1, 450 do
		local gx = (math.random() - 0.5) * 50.0
		local gz = -10.0 - math.random() * 880.0
		if math.abs(gx) > 3.2 then
			local gh = 0.50 + math.random() * 0.65
			local gw = 0.65 + math.random() * 0.55
			local s = 0.80 + math.random() * 0.40
			table.insert(M.GRASS, { x = gx, z = gz, w = gw, h = gh, s = s })
		end
	end

	-- Stationary ringed competition targets from easy (50m) to very hard (900m), at varying hill heights
	M.ENEMIES = {
		{ name = "50m",  peek_x = -8.0,  hide_x = -8.0,  base_y = 0.0, z = -50.0,  is_target = true, stationary = true, no_fire = true },
		{ name = "100m", peek_x =  8.0,  hide_x =  8.0,  base_y = 1.4, z = -100.0, is_target = true, stationary = true, no_fire = true },
		{ name = "200m", peek_x = -12.0, hide_x = -12.0, base_y = 2.4, z = -200.0, is_target = true, stationary = true, no_fire = true },
		{ name = "350m", peek_x =  12.0, hide_x =  12.0, base_y = 1.8, z = -350.0, is_target = true, stationary = true, no_fire = true },
		{ name = "500m", peek_x = -6.0,  hide_x = -6.0,  base_y = 3.2, z = -500.0, is_target = true, stationary = true, no_fire = true },
		{ name = "700m", peek_x =  6.0,  hide_x =  6.0,  base_y = 5.5, z = -700.0, is_target = true, stationary = true, no_fire = true },
		{ name = "900m", peek_x =  0.0,  hide_x =  0.0,  base_y = 7.5, z = -900.0, is_target = true, stationary = true, no_fire = true },
	}
end

local function build_level_2()
	-- Firing line concrete cover barriers (crouch at 0.95m to take full cover, stand at 1.7m to peek over)
	add_block(-2.5, 0.625, -5.0, 3.2, 1.25, 0.6, 0.48, 0.50, 0.52)
	add_block( 2.5, 0.625, -5.0, 3.2, 1.25, 0.6, 0.48, 0.50, 0.52)

	-- Sidewalks / curbs lining the main urban avenue
	add_block(-13.5, 0.12, -550.0, 5.0, 0.24, 1140.0, 0.52, 0.53, 0.54)
	add_block( 13.5, 0.12, -550.0, 5.0, 0.24, 1140.0, 0.52, 0.53, 0.54)

	-- Sniper-occupied buildings at 50m..850m
	add_window_building(-17.0, -50.0,  10.0, 8.0, 10.0, 3.2, 2.6, 2.4, { 0.62, 0.56, 0.50 })
	add_window_building( 17.0, -100.0, 10.0, 8.0, 14.0, 5.5, 2.6, 2.4, { 0.52, 0.55, 0.60 })
	add_rooftop_building(-18.0, -200.0, 12.0, 10.0, 8.0,  2.5, 2.4,      { 0.58, 0.52, 0.46 })
	add_window_building( 18.0, -300.0, 12.0, 10.0, 16.0, 6.8, 3.0, 2.6, { 0.48, 0.52, 0.56 })
	add_rooftop_building(-19.0, -450.0, 14.0, 10.0, 11.0, 3.0, 2.8,      { 0.55, 0.55, 0.53 })
	add_window_building( 19.0, -650.0, 14.0, 12.0, 20.0, 8.5, 3.4, 2.8, { 0.46, 0.49, 0.54 })
	add_window_building(  0.0, -850.0, 18.0, 14.0, 26.0, 10.5, 4.2, 3.2, { 0.56, 0.50, 0.46 })

	-- Extra non-occupied background city blocks to frame the urban skyline
	local bg_buildings = {
		{ -24, -18, 12, 12, 14, { 0.45, 0.47, 0.50 } },
		{  24, -22, 12, 14, 18, { 0.48, 0.46, 0.44 } },
		{  22, -62, 12, 12, 16, { 0.44, 0.48, 0.52 } },
		{ -22, -125, 14, 16, 22, { 0.50, 0.48, 0.45 } },
		{  23, -165, 12, 14, 19, { 0.42, 0.45, 0.49 } },
		{ -24, -260, 16, 18, 28, { 0.46, 0.44, 0.43 } },
		{  24, -370, 16, 20, 24, { 0.43, 0.46, 0.50 } },
		{ -25, -540, 18, 22, 32, { 0.49, 0.47, 0.44 } },
		{  25, -740, 18, 20, 29, { 0.44, 0.46, 0.50 } },
		{ -24, -840, 16, 18, 34, { 0.40, 0.42, 0.46 } },
		{  24, -840, 16, 18, 30, { 0.42, 0.44, 0.47 } },
	}
	for _, bg in ipairs(bg_buildings) do
		add_block(bg[1], bg[5] * 0.5, bg[2], bg[3], bg[5], bg[4], bg[6][1], bg[6][2], bg[6][3])
	end

	-- AI Enemies stationed in building windows and rooftops (hiding behind cover & peeking out)
	M.ENEMIES = {
		{ name = "50m",  peek_x = -17.0, hide_x = -19.2, base_y = 3.2,  z = -47.2,  peek_dur = 3.2, hide_dur = 2.0 },
		{ name = "100m", peek_x =  17.0, hide_x =  19.2, base_y = 5.5,  z = -97.2,  peek_dur = 3.4, hide_dur = 2.2 },
		{ name = "150m ROOF", peek_x = -16.5, hide_x = -16.5, base_y = 19.5, z = -148.0, peek_dur = 3.0, hide_dur = 2.4, vertical_peek = true },
		{ name = "200m", peek_x = -15.5, hide_x = -18.5, base_y = 8.0,  z = -196.2, peek_dur = 3.6, hide_dur = 2.2 },
		{ name = "300m", peek_x =  18.0, hide_x =  20.8, base_y = 6.8,  z = -296.2, peek_dur = 3.8, hide_dur = 2.4 },
		{ name = "380m ROOF", peek_x =  17.5, hide_x =  17.5, base_y = 22.0, z = -378.0, peek_dur = 3.4, hide_dur = 2.5, vertical_peek = true },
		{ name = "450m", peek_x = -16.0, hide_x = -19.5, base_y = 11.0, z = -446.2, peek_dur = 4.0, hide_dur = 2.4 },
		{ name = "650m", peek_x =  19.0, hide_x =  22.2, base_y = 8.5,  z = -645.5, peek_dur = 4.2, hide_dur = 2.5 },
		{ name = "850m", peek_x =   0.0, hide_x =   3.8, base_y = 11.8, z = -845.5, peek_dur = 4.5, hide_dur = 2.5 },
	}
end

local function build_level_3()
	-- Firing line concrete cover barriers (same position so player bounds match)
	add_block(-2.5, 0.625, -5.0, 3.2, 1.25, 0.6, 0.42, 0.44, 0.40)
	add_block( 2.5, 0.625, -5.0, 3.2, 1.25, 0.6, 0.42, 0.44, 0.40)

	-- Dense forest trees and undergrowth, keeping a narrow sightline to the sniper at (-14.5, -520.0)
	math.randomseed(4242)
	local sniper_x = -14.5
	local sniper_z = -520.0

	for i = 1, 95 do
		local x = (math.random() - 0.5) * 120.0
		local z = -30.0 - math.random() * 590.0
		-- Keep the middle area completely clear
		if math.abs(x) > 16.0 then
			local trunk_h = 5.5 + math.random() * 6.5
			local trunk_w = 0.65 + math.random() * 0.65
			local canopy_s = 3.8 + math.random() * 4.2
			local shade = 0.78 + math.random() * 0.42
			add_tree(x, z, trunk_h, trunk_w, canopy_s, shade)
		end
	end

	-- Low bushes / foliage mounds along the forest edges (middle stays clear)
	for i = 1, 45 do
		local x = (math.random() - 0.5) * 100.0
		local z = -18.0 - math.random() * 560.0
		if math.abs(x) > 14.0 then
			local sx = 1.6 + math.random() * 2.8
			local sy = 0.9 + math.random() * 1.2
			local sz = 1.6 + math.random() * 2.8
			local s = 0.75 + math.random() * 0.45
			add_block(x, sy * 0.5, z, sx, sy, sz, 0.16 * s, 0.25 * s, 0.12 * s)
		end
	end

	-- Subtle bush cluster beside/around the sniper for camouflage (does not block the upper silhouette)
	add_block(sniper_x - 2.2, 0.65, sniper_z - 0.6, 2.2, 1.3, 2.0, 0.15, 0.23, 0.11)
	add_block(sniper_x + 2.1, 0.60, sniper_z - 0.4, 2.0, 1.2, 1.8, 0.14, 0.22, 0.11)
	-- Backing pine tree so the sniper blends into the dark foliage behind him
	add_tree(sniper_x + 0.6, sniper_z - 5.5, 7.5, 0.9, 5.2, 0.85)

	-- Stationary camouflaged prone sniper: does not fire until the player fires first
	-- Plus a decoy silhouette to punish firing before confirming the real target
	M.ENEMIES = {
		{
			name = "FOREST SNIPER (520m)",
			peek_x = sniper_x,
			hide_x = sniper_x,
			base_y = 0.0,
			z = sniper_z,
			peek_dur = 999.0,
			hide_dur = 0.0,
			stationary = true,
			wait_for_player_fire = true,
			camo = true,
			prone = true,
		},
		{
			name = "DECOY (360m)",
			peek_x = 18.5,
			hide_x = 18.5,
			base_y = 0.0,
			z = -360.0,
			peek_dur = 999.0,
			hide_dur = 0.0,
			stationary = true,
			wait_for_player_fire = true,
			camo = true,
			is_decoy = true,
		},
	}
end

M.player_pos = vmath.vector3(0.0, 1.7, 0.0)
M.player_alive = true
M.killcam_active = false
M.pending_enemy_shots = {}

function M.get_terrain_y(x, z)
	if M.level ~= 1 or z > -60.0 then return 0.0 end
	local ramp = math.min(1.0, (-z - 60.0) / 890.0)
	local wave = 2.0 * math.sin(-z * 0.013) * math.cos(x * 0.028) + 1.0 * math.sin(-z * 0.024 + x * 0.020) + 1.6
	local h = ramp * wave
	return (h > 0.0) and h or 0.0
end

function M.load_level(level_num)
	M.level = level_num
	M.BLOCKS = {}
	M.TREES = {}
	M.HILLS = {}
	M.SIGN_COLLIDERS = {}
	M.ENEMIES = {}
	M.pending_enemy_shots = {}
	M.player_has_fired = false
	M.level_cleared = false
	M.reset_stats()

	if level_num == 3 then
		build_level_3()
		M.level_banner = "LEVEL 3: FOREST\nFind the camouflaged sniper through your scope. He waits for you to fire."
	elseif level_num == 2 then
		build_level_2()
		M.level_banner = "LEVEL 2: URBAN RANGE\nEliminate all AI enemies (50m..850m) & LMB to fire"
	else
		build_level_1()
		M.level_banner = "LEVEL 1: TARGET RANGE\nHit the ringed targets (50m..900m). Bullseye = 100 pts!"
	end

	for idx, e in ipairs(M.ENEMIES) do
		e.x = e.peek_x
		e.y = e.is_target and (M.get_terrain_y(e.x, e.z) + 2.25 + math.abs(e.z) * 0.0085) or (e.prone and (e.base_y + 0.28) or (e.base_y + 1.305))
		e.hp = 100
		e.max_hp = 100
		e.alive = true
		e.peeking = e.stationary and true or (idx % 2 == 1)
		e.state_timer = 1.5 + idx * 0.5
		e.alert_timer = 0.0
		e.fire_timer = e.wait_for_player_fire and 2.8 or (2.5 + idx * 0.8)
		e.fall_angle = 0.0
		e.root_id = nil
	end

	M.level_just_started = true
end

M.load_level(1)

function M.on_enemy_hit(enemy, is_headshot)
	if not enemy.alive then
		return false
	end
	local dmg = is_headshot and 100 or 50
	enemy.hp = math.max(0, enemy.hp - dmg)
	enemy.alert_timer = 3.0
	if is_headshot and enemy.head_id then
		go.delete(enemy.head_id, true)
		enemy.head_id = nil
	end
	if enemy.hp <= 0 then
		enemy.alive = false
		return true
	end
	return false
end

function M.alert_nearby_enemies(pos, radius)
	local r2 = radius * radius
	for _, e in ipairs(M.ENEMIES) do
		if e.alive then
			local dx = e.x - pos.x
			local dz = e.z - pos.z
			if (dx * dx + dz * dz) <= r2 then
				e.alert_timer = 2.5
			end
		end
	end
end

-- Ray-AABB intersection for segment p0 -> p1
local function intersect_segment_aabb(p0, p1, min_b, max_b)
	local d = p1 - p0
	local tmin = 0.0
	local tmax = 1.0
	local hit_normal = vmath.vector3(0, 0, 1)

	local axes = { "x", "y", "z" }
	for _, a in ipairs(axes) do
		local da = d[a]
		local p0a = p0[a]
		local min_a = min_b[a]
		local max_a = max_b[a]

		if math.abs(da) < 1e-8 then
			if p0a < min_a or p0a > max_a then
				return nil
			end
		else
			local inv = 1.0 / da
			local t1 = (min_a - p0a) * inv
			local t2 = (max_a - p0a) * inv
			local n_sign = -1.0
			if t1 > t2 then
				t1, t2 = t2, t1
				n_sign = 1.0
			end
			if t1 > tmin then
				tmin = t1
				hit_normal = vmath.vector3(0, 0, 0)
				hit_normal[a] = n_sign
			end
			if t2 < tmax then tmax = t2 end
			if tmin > tmax then
				return nil
			end
		end
	end

	return tmin, hit_normal
end

function M.get_terrain_y(x, z)
	if M.level ~= 1 or z > -60.0 then return 0.0 end
	local ramp = math.min(1.0, (-z - 60.0) / 890.0)
	local wave = 2.0 * math.sin(-z * 0.013) * math.cos(x * 0.028) + 1.0 * math.sin(-z * 0.024 + x * 0.020) + 1.6
	local h = ramp * wave
	return (h > 0.0) and h or 0.0
end

-- Checks segment p0 -> p1 against urban blocks and ground plane (used for enemy bullets too)
function M.check_environment_hit(p0, p1)
	local best_t = 2.0
	local best_hit = nil

	for _, blk in ipairs(M.BLOCKS) do
		local hx, hy, hz = blk.sx * 0.5, blk.sy * 0.5, blk.sz * 0.5
		local min_b = vmath.vector3(blk.cx - hx, blk.cy - hy, blk.cz - hz)
		local max_b = vmath.vector3(blk.cx + hx, blk.cy + hy, blk.cz + hz)
		local bt, bn = intersect_segment_aabb(p0, p1, min_b, max_b)
		if bt and bt < best_t then
			best_t = bt
			best_hit = {
				pos = p0 + (p1 - p0) * bt,
				normal = bn,
				kind = "wall",
				t = bt,
			}
		end
	end

	if M.SIGN_COLLIDERS then
		for _, blk in ipairs(M.SIGN_COLLIDERS) do
			local hx, hy, hz = blk.sx * 0.5, blk.sy * 0.5, blk.sz * 0.5
			local min_b = vmath.vector3(blk.cx - hx, blk.cy - hy, blk.cz - hz)
			local max_b = vmath.vector3(blk.cx + hx, blk.cy + hy, blk.cz + hz)
			local bt, bn = intersect_segment_aabb(p0, p1, min_b, max_b)
			if bt and bt < best_t then
				best_t = bt
				best_hit = {
					pos = p0 + (p1 - p0) * bt,
					normal = bn,
					kind = "wall",
					t = bt,
				}
			end
		end
	end

	-- Check smooth perturbed Level 1 terrain mesh (exact match with range_terrain.glb)
	if M.level == 1 then
		local steps = 10
		for s = 1, steps do
			local t = s / steps
			local px = p0.x + (p1.x - p0.x) * t
			local py = p0.y + (p1.y - p0.y) * t
			local pz = p0.z + (p1.z - p0.z) * t
			local hy = M.get_terrain_y(px, pz)
			if py <= hy and t < best_t then
				best_t = t
				local eps = 1.0
				local dyx = (M.get_terrain_y(px + eps, pz) - M.get_terrain_y(px - eps, pz)) / (2.0 * eps)
				local dyz = (M.get_terrain_y(px, pz + eps) - M.get_terrain_y(px, pz - eps)) / (2.0 * eps)
				local n = vmath.normalize(vmath.vector3(-dyx, 1.0, -dyz))
				best_hit = {
					pos = vmath.vector3(px, hy, pz),
					normal = n,
					kind = "ground",
					t = t,
				}
				break
			end
		end
	end

	if p0.y >= M.GROUND_BOUNDS.y and p1.y < M.GROUND_BOUNDS.y then
		local dy = p1.y - p0.y
		if math.abs(dy) > 1e-8 then
			local t = (M.GROUND_BOUNDS.y - p0.y) / dy
			if t >= 0.0 and t <= 1.0 and t < best_t then
				local hp = p0 + (p1 - p0) * t
				if hp.x >= M.GROUND_BOUNDS.min_x and hp.x <= M.GROUND_BOUNDS.max_x
					and hp.z >= M.GROUND_BOUNDS.min_z and hp.z <= M.GROUND_BOUNDS.max_z then
					best_t = t
					best_hit = {
						pos = hp,
						normal = vmath.vector3(0, 1, 0),
						kind = "ground",
						t = t,
					}
				end
			end
		end
	end

	return best_hit
end

-- Checks segment p0 -> p1 against alive AI enemies (head + body), urban blocks, and ground.
function M.check_segment_hit(p0, p1)
	local best_hit = M.check_environment_hit(p0, p1)
	local best_t = best_hit and best_hit.t or 2.0

	for _, e in ipairs(M.ENEMIES) do
		if e.is_target and e.alive then
			-- Full 2.0m x 2.0m ringed competition target AABB (front face at e.z + 0.12)
			local t_min = vmath.vector3(e.x - 1.0, e.y - 1.0, e.z - 0.08)
			local t_max = vmath.vector3(e.x + 1.0, e.y + 1.0, e.z + 0.14)
			local tt, tn = intersect_segment_aabb(p0, p1, t_min, t_max)
			if tt and tt < best_t then
				best_t = tt
				local hp = p0 + (p1 - p0) * tt
				best_hit = {
					pos = hp,
					normal = tn,
					kind = "enemy",
					enemy = e,
					is_headshot = false,
					t = tt,
				}
			end
		elseif e.alive then
			-- Head AABB: visual head is centered at (e.x, e.y + 0.558, e.z), size 0.34
			local head_min = vmath.vector3(e.x - 0.17, e.y + 0.388, e.z - 0.17)
			local head_max = vmath.vector3(e.x + 0.17, e.y + 0.728, e.z + 0.17)
			local ht, hn = intersect_segment_aabb(p0, p1, head_min, head_max)
			if ht and ht < best_t then
				best_t = ht
				best_hit = {
					pos = p0 + (p1 - p0) * ht,
					normal = hn,
					kind = "enemy",
					enemy = e,
					is_headshot = true,
					t = ht,
				}
			end

			-- Body AABB (torso + legs): from e.base_y to e.y + 0.45
			local body_min = vmath.vector3(e.x - 0.28, e.base_y, e.z - 0.16)
			local body_max = vmath.vector3(e.x + 0.28, e.y + 0.45, e.z + 0.16)
			local bt, bn = intersect_segment_aabb(p0, p1, body_min, body_max)
			if bt and bt < best_t then
				best_t = bt
				best_hit = {
					pos = p0 + (p1 - p0) * bt,
					normal = bn,
					kind = "enemy",
					enemy = e,
					is_headshot = false,
					t = bt,
				}
			end
		elseif not e.is_target then
			-- Fallen enemy body blocks bullets so they don't pass through onto walls behind
			local dead_min = vmath.vector3(e.x - 0.28, e.base_y, e.z - 0.80)
			local dead_max = vmath.vector3(e.x + 0.28, e.base_y + 0.38, e.z + 1.30)
			local dt_hit, dn = intersect_segment_aabb(p0, p1, dead_min, dead_max)
			if dt_hit and dt_hit < best_t then
				best_t = dt_hit
				best_hit = {
					pos = p0 + (p1 - p0) * dt_hit,
					normal = dn,
					kind = "enemy",
					enemy = e,
					is_headshot = false,
					t = dt_hit,
				}
			end
		end
	end

	return best_hit
end

return M
