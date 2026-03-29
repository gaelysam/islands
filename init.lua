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

core.set_gen_notify('custom', nil, {'islands:time'})
local ngen = 0
local sumtime = 0
local sumtime2 = 0
core.register_on_generated(function()
	local gennotify = core.get_mapgen_object('gennotify')
	local t = gennotify.custom['islands:time']
	ngen = ngen + 1
	sumtime = sumtime + t
	sumtime2 = sumtime2 + t*t
end)

core.register_on_shutdown(function()
	local avg = sumtime / ngen
	local std = math.sqrt(sumtime2/ngen - avg*avg)
	core.log("action", ("[islands] Mapgen statistics:\n- Mapgen calls: %4d\n- Mean time: %5.3f s\n- Standard deviation: %5.3f s"):format(ngen, avg, std))
end)

local get_terrain_height = common.get_terrain_height

local nobj_terrain, nobj_hills, nobj_cliffs
local init = false

minetest.register_on_newplayer(function(obj)
	if not init then
		init = true

		nobj_terrain = core.get_value_noise(common.np_terrain)
		nobj_hills = core.get_value_noise(common.np_hills)
		nobj_cliffs = core.get_value_noise(common.np_cliffs)

		core.set_timeofday(0.30)
	end

	local pos = {x=1, y=1}
	local th=nobj_terrain:get_2d(pos)
	local hh=nobj_hills:get_2d(pos)
	local ch=nobj_cliffs:get_2d(pos)
	local height = get_terrain_height(
		nobj_terrain:get_2d(pos), nobj_hills:get_2d(pos), nobj_cliffs:get_2d(pos)
	)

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
