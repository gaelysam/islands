local common = dofile(core.get_modpath(core.get_current_modname()) .. '/common.lua')

local convex = true

local min = math.min
local max = math.max
local ceil = math.ceil
local random = math.random

local result_heightmap = {}

-- Get the content IDs for the nodes used.

local c_stone = minetest.get_content_id("default:stone")
local c_sand = minetest.get_content_id("default:sand")
local c_sand_dark = minetest.get_content_id("islands:seabed")
local c_dirt = minetest.get_content_id("default:dirt")
local c_dirt_g = minetest.get_content_id("default:dirt_with_grass")
local c_dirt_l = minetest.get_content_id("default:dirt_with_rainforest_litter")
local c_snow = minetest.get_content_id("default:dirt_with_snow")
local c_water     = minetest.get_content_id("default:water_source")


-- Initialize noise object to nil. It will be created once only during the
-- generation of the first mapchunk, to minimise memory use.

local nobj_terrain = nil
local nobj_var = nil
local nobj_hills = nil
local nobj_cliffs = nil
local nobj_trees = nil


-- Localise noise buffer table outside the loop, to be re-used for all
-- mapchunks, therefore minimising memory use.

local nvals_terrain = {}
local isln_terrain = nil
local isln_var = nil
local isln_hills = nil
local isln_cliffs = nil
local isln_trees = nil


-- Localise data buffer table outside the loop, to be re-used for all
-- mapchunks, therefore minimising memory use.

local data = {}

local get_terrain_height = common.get_terrain_height
local hills_offset = common.hills_offset
local hills_thresh = common.hills_thresh

-- On generated function.

local init = false
-- 'minp' and 'maxp' are the minimum and maximum positions of the mapchunk that
-- define the 3D volume.
minetest.register_on_generated(function(vm, minp, maxp, seed)
	-- Start time of mapchunk generation.
	local t0 = os.clock()

	if not init then
		init = true

		local permapdims = {x = maxp.x-minp.x+1, y = maxp.z-minp.z+1, z=1}
		nobj_terrain = core.get_value_noise_map(common.np_terrain, permapdims)
		nobj_var     = core.get_value_noise_map(common.np_var,     permapdims)
		nobj_hills   = core.get_value_noise_map(common.np_hills,   permapdims)
		nobj_cliffs  = core.get_value_noise_map(common.np_cliffs,  permapdims)
		nobj_trees   = core.get_value_noise_map(common.np_trees,   permapdims)
	end

	local minp2d = {x=minp.x, y=minp.z}

	-- base terrain
	isln_terrain=nobj_terrain:get_2d_map_flat(minp2d, isln_terrain)

	-- base variation
	isln_var=convex and nobj_var:get_2d_map_flat(minp2d, isln_var)

	-- hills
	isln_hills=nobj_hills:get_2d_map_flat({x=minp2d.x+hills_offset,y=minp2d.y+hills_offset}, isln_hills)

	-- cliffs
	isln_cliffs=nobj_cliffs:get_2d_map_flat(minp2d, isln_cliffs)

	-- trees
	isln_trees=nobj_trees:get_2d_map_flat(minp2d, isln_trees)

	local emin, emax = vm:get_emerged_area()
	local area = VoxelArea:new{MinEdge = emin, MaxEdge = emax}
	vm:get_data(data)


	local i = 1
	for z = minp.z, maxp.z do
		for x = minp.x, maxp.x do
			local theight = isln_terrain[i] + (convex and isln_var[i] or 0)
			local hheight = isln_hills[i]
			local cheight = isln_cliffs[i]
			result_heightmap[i]=get_terrain_height(theight,hheight,cheight)
			i = i + 1
		end
	end

	i = 1
	local noise_ystride = maxp.x - minp.x + 1
	local map_ystride = area.ystride
	for z = minp.z, maxp.z do
		for x = minp.x, maxp.x do
			local theight = result_heightmap[i]

			local dirt = (theight > 2 and theight < hills_thresh and isln_trees[i] > 0) and c_dirt_l or c_dirt_g

			local y_land = ceil(theight)
			local vi = area:index(x, minp.y, z)
			for y = minp.y, min(max(y_land, 1), maxp.y) do
				if y < y_land then
					data[vi] = c_stone
				elseif y==y_land then
					data[vi] = y < -3 and c_sand_dark or y<4 and c_sand or (y<60-random(3) and dirt or c_snow)
				elseif y <= 1 then
					data[vi] = c_water
				end

				vi = vi + map_ystride
			end

			i = i + 1
		end
	end

	vm:set_data(data)
	minetest.generate_decorations(vm)
	minetest.generate_ores(vm)
	vm:update_liquids()
	vm:calc_lighting()
--	vm:update_liquids()
--	vm:update_liquids()
-- 	minetest.after(0,function()
-- 		minetest.fix_light(minp,maxp)
-- 	end)

	-- Print generation time of this mapchunk.
	local chugent = os.clock() - t0
	core.log('verbose', "[islands] Mapchunk generation time " .. ceil(chugent*1000) .. " ms")
	core.save_gen_notify('islands:time', chugent)
end)
