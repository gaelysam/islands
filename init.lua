islands= {}

local mpath = minetest.get_modpath('islands')



dofile(mpath ..'/registerstuff.lua')
dofile(mpath ..'/weather.lua')
local common = dofile(mpath .. '/common.lua')

core.register_mapgen_script(mpath .. '/mapgen.lua')


-- Set singlenode mapgen (air nodes only).
-- Disable the engine lighting calculation since that will be done for a
-- mapchunk of air nodes and will be incorrect after we place nodes.

--minetest.set_mapgen_params({mgname = "singlenode", flags = "nolight"})

minetest.set_mapgen_setting('mg_name','singlenode',true)
minetest.set_mapgen_setting('flags','nolight',true)

local get_terrain_height = common.get_terrain_height

minetest.register_on_newplayer(function(obj)
	local nobj_terrain = minetest.get_perlin_map(common.np_terrain, {x=1,y=1,z=0})
	local nobj_hills = minetest.get_perlin_map(common.np_hills, {x=1,y=1,z=0})
	local nobj_cliffs = minetest.get_perlin_map(common.np_cliffs, {x=1,y=1,z=0})
	local th=nobj_terrain:get_2d_map({x=1,y=1})
	local hh=nobj_hills:get_2d_map({x=1,y=1})
	local ch=nobj_cliffs:get_2d_map({x=1,y=1})
	local height = get_terrain_height(th[1][1],hh[1][1],ch[1][1])

	minetest.set_timeofday(0.30)
	local inv = obj:get_inventory()
	inv:add_item('main','binoculars:binoculars')
	local pos = obj:get_pos()
	local node = minetest.get_node(pos)
	if height<2 then
		pos.y = 2
		minetest.add_entity(pos,'boats:boat')
		pos.y = 3
		obj:set_pos(pos)
	else
		inv:add_item("main", "boats:boat")
		pos.y=height+2
		obj:set_pos(pos)
	end
	return true
end
)
