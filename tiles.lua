local concrete = data.raw.tile["refined-concrete"]
-- Each strip has four clockwise directions, except the single enclosed frame.
local function edge_layout(picture, side_count)
	local function strip(row, count)
		return { spritesheet = picture, x = 0, y = row * 64, count = count or 1, scale = 0.5, tile_height = 1 }
	end
	return {
		x_offset = 0,
		y_offset = 0,
		side = strip(0, side_count or 8),
		inner_corner = strip(4),
		outer_corner = strip(8),
		u_transition = strip(12),
		o_transition = strip(16),
	}
end

local function quay(transition)
	-- The wall, contact shadow and wet line share the rail's right-angle footprint.
	transition.background_enabled = true
	transition.background_layout = edge_layout("__factory-tiles__/graphics/terrain/titanium-quay.png", 1)
	transition.effect_map_layout = nil
	transition.effect_map_enabled = false
end

local function titanium_edge(transition)
	transition.overlay_layout = edge_layout("__factory-tiles__/graphics/terrain/titanium-edge.png")
	transition.mask_layout = edge_layout("__factory-tiles__/graphics/terrain/titanium-mask.png")
end

-- Base Concrete unlocks refined concrete. Each subsequent study unlocks one floor.
local floor_research = {
	["polished-concrete"] = { prerequisites = { "concrete" }, count = 50 },
	["cleanroom"] = { prerequisites = { "yokaze-polished-concrete", "plastics" }, count = 100 },
	["esd-ceramic"] = { prerequisites = { "yokaze-cleanroom" }, count = 150 },
	["heavy-steel"] = { prerequisites = { "yokaze-esd-ceramic" }, count = 200 },
	["space-alloy"] = {
		prerequisites = { "yokaze-heavy-steel", "low-density-structure" },
		count = 200,
		chemical = true,
	},
	["carbon-composite"] = { prerequisites = { "yokaze-space-alloy" }, count = 250, chemical = true },
	["space-factory"] = { prerequisites = { "yokaze-carbon-composite" }, count = 300, chemical = true },
	["multifunctional"] = { prerequisites = { "yokaze-space-factory" }, count = 350, chemical = true },
	["monolith"] = {
		prerequisites = { "yokaze-multifunctional", "space-science-pack" },
		count = 400,
		chemical = true,
		space = true,
	},
}

-- Registration order sets the layer for grades 04 through 12.
local next_layer = concrete.layer + 3
local function add_floor(id, number, color, ingredients, pixels_per_tile, batch_size)
	local name = "yokaze-" .. id
	local order = "[factory-tiles]-" .. number .. "[" .. id .. "]"
	local tile = table.deepcopy(concrete)
	tile.name = name
	tile.order = "a[artificial]-d" .. order
	tile.minable.result = name
	tile.map_color = color
	tile.layer = next_layer
	next_layer = next_layer + 1
	tile.transition_overlay_layer_offset = 0

	titanium_edge(tile.variants.transition)
	-- Keep the live tile lists so other mods can extend them during the data stage.
	for i, transition in ipairs(tile.transitions) do
		transition.to_tiles = concrete.transitions[i].to_tiles
		titanium_edge(transition)
		if transition.transition_group == water_transition_group_id then
			quay(transition)
		end
	end
	-- Change only the copied land/water joins. Leave map limits and vanilla tiles alone.
	for _, join in ipairs(tile.transitions_between_transitions) do
		local a, b = join.transition_group1, join.transition_group2
		if
			(a == default_transition_group_id and b == water_transition_group_id)
			or (b == default_transition_group_id and a == water_transition_group_id)
		then
			titanium_edge(join)
			quay(join)
		end
	end

	-- All sheets span 16 tiles. Only the floor surface varies in pixel density.
	tile.variants.material_texture_width_in_tiles = 16
	tile.variants.material_texture_height_in_tiles = 16
	tile.variants.material_background = {
		picture = "__factory-tiles__/graphics/terrain/" .. id .. ".png",
		count = 1,
		scale = 32 / (pixels_per_tile or 64),
	}

	local item = table.deepcopy(data.raw.item["refined-concrete"])
	item.name = name
	item.order = "b[concrete]-z" .. order
	item.icons = nil
	item.icon = "__factory-tiles__/graphics/icons/" .. id .. ".png"
	item.icon_size = 64
	item.place_as_tile.result = name

	-- Keep throughput at five tiles per second for both batch sizes.
	batch_size = batch_size or 10
	local recipe = {
		type = "recipe",
		name = name,
		enabled = false,
		categories = { "crafting" },
		energy_required = batch_size / 5,
		ingredients = ingredients,
		results = { { type = "item", name = name, amount = batch_size } },
	}

	data:extend({ tile, item, recipe })
	local unlock = { type = "unlock-recipe", recipe = name }
	local research = floor_research[id]

	local packs = { { "automation-science-pack", 1 }, { "logistic-science-pack", 1 } }
	if research.chemical then
		table.insert(packs, { "chemical-science-pack", 1 })
	end
	if research.space then
		table.insert(packs, { "space-science-pack", 1 })
	end
	data:extend({
		{
			type = "technology",
			name = name,
			icon = "__factory-tiles__/graphics/technology/" .. id .. ".png",
			icon_size = 256,
			order = order,
			prerequisites = research.prerequisites,
			effects = { unlock },
			unit = {
				count = research.count,
				ingredients = packs,
				time = 30,
			},
		},
	})
end

-- Higher grades draw above lower ones. Grade 04 starts above both hazard orientations.
add_floor("polished-concrete", "04", { r = 153, g = 151, b = 148 }, {
	{ type = "item", name = "refined-concrete", amount = 10 },
	{ type = "item", name = "stone-brick", amount = 2 },
})
add_floor("cleanroom", "05", { r = 157, g = 189, b = 171 }, {
	{ type = "item", name = "refined-concrete", amount = 10 },
	{ type = "item", name = "plastic-bar", amount = 2 },
})
add_floor("esd-ceramic", "06", { r = 195, g = 193, b = 195 }, {
	{ type = "item", name = "refined-concrete", amount = 10 },
	{ type = "item", name = "stone-brick", amount = 2 },
	{ type = "item", name = "copper-cable", amount = 2 },
})
add_floor("heavy-steel", "07", { r = 88, g = 86, b = 83 }, {
	{ type = "item", name = "refined-concrete", amount = 10 },
	{ type = "item", name = "steel-plate", amount = 2 },
})
add_floor("space-alloy", "08", { r = 168, g = 162, b = 152 }, {
	{ type = "item", name = "low-density-structure", amount = 1 },
	{ type = "item", name = "iron-plate", amount = 8 },
	{ type = "item", name = "copper-plate", amount = 2 },
	{ type = "item", name = "steel-plate", amount = 1 },
}, 64, 20)
add_floor("carbon-composite", "09", { r = 31, g = 43, b = 59 }, {
	{ type = "item", name = "low-density-structure", amount = 1 },
	{ type = "item", name = "iron-plate", amount = 6 },
	{ type = "item", name = "copper-plate", amount = 4 },
	{ type = "item", name = "coal", amount = 6 },
}, 64, 20)
add_floor("space-factory", "10", { r = 105, g = 76, b = 61 }, {
	{ type = "item", name = "low-density-structure", amount = 1 },
	{ type = "item", name = "iron-plate", amount = 5 },
	{ type = "item", name = "copper-plate", amount = 5 },
	{ type = "item", name = "electronic-circuit", amount = 3 },
}, 64, 20)
add_floor("multifunctional", "11", { r = 141, g = 161, b = 181 }, {
	{ type = "item", name = "low-density-structure", amount = 1 },
	{ type = "item", name = "iron-plate", amount = 4 },
	{ type = "item", name = "copper-plate", amount = 6 },
	{ type = "item", name = "advanced-circuit", amount = 2 },
}, 64, 20)
add_floor("monolith", "12", { r = 56, g = 56, b = 54 }, {
	{ type = "item", name = "iron-plate", amount = 8 },
	{ type = "item", name = "copper-plate", amount = 4 },
	{ type = "item", name = "coal", amount = 6 },
	{ type = "item", name = "sulfur", amount = 2 },
}, 64, 20)
