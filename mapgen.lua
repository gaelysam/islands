local common = dofile(core.get_modpath(core.get_current_modname()) .. '/common.lua')

local convex = true

local ceil = math.ceil
local random = math.random

local base_heightmap = {}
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

-- 'minp' and 'maxp' are the minimum and maximum positions of the mapchunk that
-- define the 3D volume.
minetest.register_on_generated(function(vm, minp, maxp, seed)
	-- Start time of mapchunk generation.
	local t0 = os.clock()

	local sidelen = maxp.x - minp.x + 1
--	local permapdims3d = {x = sidelen, y = sidelen, z = sidelen}
	local permapdims3d = {x = sidelen, y = sidelen, z = 0}

	-- base terrain
	nobj_terrain = nobj_terrain or
		minetest.get_perlin_map(common.np_terrain, permapdims3d)
	isln_terrain=nobj_terrain:get_2d_map({x=minp.x,y=minp.z})

	-- base variation
	nobj_var = nobj_var or
		minetest.get_perlin_map(common.np_var, permapdims3d)
	isln_var=nobj_var:get_2d_map({x=minp.x,y=minp.z})

	-- hills
	nobj_hills = nobj_hills or
		minetest.get_perlin_map(common.np_hills, permapdims3d)
	isln_hills=nobj_hills:get_2d_map({x=minp.x+hills_offset,y=minp.z+hills_offset})

	-- cliffs
	nobj_cliffs = nobj_cliffs or
		minetest.get_perlin_map(common.np_cliffs, permapdims3d)
	isln_cliffs=nobj_cliffs:get_2d_map({x=minp.x,y=minp.z})

	-- trees
	nobj_trees = nobj_trees or
		minetest.get_perlin_map(common.np_trees, permapdims3d)
	isln_trees=nobj_trees:get_2d_map({x=minp.x,y=minp.z})

	local emin, emax = vm:get_emerged_area()
	local area = VoxelArea:new{MinEdge = emin, MaxEdge = emax}
	vm:get_data(data)


	for z = 1, sidelen do
		base_heightmap[z]={}
		result_heightmap[z]={}
		for x = 1, sidelen do
			local theight = isln_terrain[z][x] + (convex and isln_var[z][x] or 0)
			local hheight = isln_hills[z][x]
			local cheight = isln_cliffs[z][x]
			base_heightmap[z][x]=theight
			result_heightmap[z][x]=get_terrain_height(theight,hheight,cheight)
		end
	end

	for z = minp.z, maxp.z do
		for y = minp.y, maxp.y do
			for x = minp.x, maxp.x do
				local vi = area:index(x, y, z)
				local bheight = base_heightmap[z-minp.z+1][x-minp.x+1]
				local theight = result_heightmap[z-minp.z+1][x-minp.x+1]

				local dirt = (theight > 2 and theight < hills_thresh and isln_trees[z-minp.z+1][x-minp.x+1] > 0) and c_dirt_l or c_dirt_g

				if theight > y then
					data[vi] = c_stone
				elseif y==ceil(theight) then
					data[vi]= y < -3 and c_sand_dark or y<4 and c_sand or (y<60-random(3) and dirt or c_snow)
				elseif y <= 1 then
					data[vi] = c_water
				end
			end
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
	local chugent = ceil((os.clock() - t0) * 1000)
	print ("[islands] Mapchunk generation time " .. chugent .. " ms")
end)
