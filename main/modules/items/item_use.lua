local ItemUse = {}

local ItemClass = require("main.modules.items.item_class")
local AttackType = require("main.modules.items.attack_type")
local InputHandler = require("main.modules.input_handler")
local Camera = require("main.modules.camera")

local function wrap_angle(a)
	return math.atan2(math.sin(a), math.cos(a))
end

local function in_sweep(user, sweep, reach, target)
	local dx = target.pos.x - user.pos.x
	local dy = target.pos.y - user.pos.y

	local distance = math.sqrt(dx * dx + dy * dy) - target.dimensions.width / 2
	if distance > reach then return false end

	local offset = wrap_angle(math.atan2(dy, dx) - sweep.start)

	if sweep.angle >= 0 then
		return offset >= 0 and offset <= sweep.angle
	else
		return offset <= 0 and offset >= sweep.angle
	end
end

local function get_sweep_hits(user, sweep, reach, entities)
	local hits = {}
	for _, target in pairs(entities) do
		if target ~= user and in_sweep(user, sweep, reach, target) then
			table.insert(hits, target)
		end
	end
	return hits
end

local AttackHandlers = {
	[AttackType.SWEEP] = {
		start = function(item, user)
			user.sweep = { start = user.aim_rotation, last = user.aim_rotation, angle = 0 }
		end,

		hold = function(item, user)
			local sweep = user.sweep
			sweep.angle = sweep.angle + wrap_angle(user.aim_rotation - sweep.last)
			sweep.last = user.aim_rotation

			local max = math.rad(item.max_sweep)
			sweep.angle = math.max(-max, math.min(max, sweep.angle))
		end,

		release = function(item, user, entities)
			local hits = get_sweep_hits(user, user.sweep, item.reach, entities)
			user.swing = { start = user.sweep.start, time = 0.15 }
			user.sweep = nil
			return hits
		end
	}
}

function ItemUse:update(user, entities)
	local held = InputHandler.keys[hash("lmb")]
	local was_held = user.use_held
	user.use_held = held

	local item = ItemClass[user.holding]
	if not item or not item.use then return end

	local handler = AttackHandlers[item.use.attack_type]

	if held and not was_held then
		handler.start(item, user)
	elseif held then
		handler.hold(item, user)
	elseif was_held then
		Camera:shake(0.8, 0.2)
		return handler.release(item, user, entities)
	end
end

return ItemUse
