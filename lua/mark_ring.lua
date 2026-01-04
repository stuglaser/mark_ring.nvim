local M = {}

local config = {
	mark_letter = 'm',
	max_stack_size = 50,
	notify = true
}

-- Helper: Get or create stack for buffer
local function get_stack(bufnr)
	if not vim.b[bufnr].mark_ring_stack then
		vim.b[bufnr].mark_ring_stack = {}
	end
	return vim.b[bufnr].mark_ring_stack
end

-- Helper: Push position onto stack
local function push_to_stack(bufnr, position)
	local stack = get_stack(bufnr)

	-- Enforce max stack size by removing oldest entry
	if #stack >= config.max_stack_size then
		table.remove(stack, 1)
	end

	table.insert(stack, position)
	vim.b[bufnr].mark_ring_stack = stack
end

-- Helper: Pop from stack
local function pop_from_stack(bufnr)
	local stack = get_stack(bufnr)

	if #stack == 0 then
		return nil
	end

	local position = table.remove(stack)
	vim.b[bufnr].mark_ring_stack = stack
	return position
end

-- Helper: Peek at top of stack without removing
local function peek_stack(bufnr)
	local stack = get_stack(bufnr)
	if #stack == 0 then
		return nil
	end
	return stack[#stack]
end

-- Helper: Get current position
local function get_current_position()
	local bufnr = vim.api.nvim_get_current_buf()
	local cursor = vim.api.nvim_win_get_cursor(0)
	return {
		line = cursor[1],
		col = cursor[2],
		bufnr = bufnr
	}
end

-- Helper: Get mark position
local function get_mark_position(bufnr, letter)
	local ok, mark = pcall(vim.api.nvim_buf_get_mark, bufnr, letter)
	if not ok or not mark or mark[1] == 0 then
		return nil
	end
	return {
		line = mark[1],
		col = mark[2],
		bufnr = bufnr
	}
end

-- Helper: Set mark position
local function set_mark_position(bufnr, letter, line, col)
	pcall(vim.api.nvim_buf_set_mark, bufnr, letter, line, col, {})
end

-- Helper: Validate and jump to position
local function jump_to_position(pos)
	if not pos then
		return false
	end

	local bufnr = pos.bufnr
	local line = pos.line
	local col = pos.col

	-- Validate buffer exists
	if not vim.api.nvim_buf_is_valid(bufnr) then
		if config.notify then
			vim.notify("Buffer no longer valid", vim.log.levels.WARN)
		end
		return false
	end

	-- Switch to buffer if different
	local current_buf = vim.api.nvim_get_current_buf()
	if bufnr ~= current_buf then
		vim.api.nvim_set_current_buf(bufnr)
	end

	-- Validate line is within bounds
	local line_count = vim.api.nvim_buf_line_count(bufnr)
	if line > line_count then
		line = line_count
	end
	if line < 1 then
		line = 1
	end

	-- Set cursor position
	pcall(vim.api.nvim_win_set_cursor, 0, {line, col})
	return true
end

-- Helper: Notify user
local function notify(message, level)
	if config.notify then
		vim.notify(message, level or vim.log.levels.INFO)
	end
end

-- Public API: Setup
function M.setup(opts)
	config = vim.tbl_extend('force', config, opts or {})
end

-- Public API: Set mark (pushes old value to stack)
function M.set_mark_with_push()
	local current_pos = get_current_position()
	local bufnr = current_pos.bufnr
	local old_mark = get_mark_position(bufnr, config.mark_letter)

	-- If mark exists, push it to stack before updating
	if old_mark then
		push_to_stack(bufnr, {
			line = old_mark.line,
			col = old_mark.col,
			bufnr = old_mark.bufnr
		})
	end

	-- Set mark to current position
	set_mark_position(bufnr, config.mark_letter, current_pos.line, current_pos.col)

	if old_mark then
		notify("Mark '" .. config.mark_letter .. "' set (pushed old to stack)")
	else
		notify("Mark '" .. config.mark_letter .. "' set")
	end
end

-- Public API: Swap point and mark
function M.swap_point_and_mark()
	local current_pos = get_current_position()
	local bufnr = current_pos.bufnr
	local mark_pos = get_mark_position(bufnr, config.mark_letter)

	if not mark_pos then
		-- Mark not set, initialize it to current position
		set_mark_position(bufnr, config.mark_letter, current_pos.line, current_pos.col)
		notify("Mark '" .. config.mark_letter .. "' set")
		return
	end

	-- Check if mark is at the same position as cursor
	if mark_pos.line == current_pos.line and mark_pos.col == current_pos.col then
		notify("Mark '" .. config.mark_letter .. "' is at current position")
		return
	end

	-- Set mark to current position
	set_mark_position(bufnr, config.mark_letter, current_pos.line, current_pos.col)

	-- Jump to old mark position
	jump_to_position(mark_pos)
	notify("Swapped point and mark")
end

-- Public API: Pop mark
function M.pop_mark()
	local bufnr = vim.api.nvim_get_current_buf()
	local mark_pos = get_mark_position(bufnr, config.mark_letter)

	if not mark_pos then
		notify("Mark '" .. config.mark_letter .. "' not set", vim.log.levels.WARN)
		return
	end

	-- Jump to mark position first
	jump_to_position(mark_pos)

	-- Pop from stack and set mark to popped position
	local popped = pop_from_stack(bufnr)
	if popped then
		set_mark_position(bufnr, config.mark_letter, popped.line, popped.col)
		notify("Popped mark")
	else
		notify("Mark ring empty")
	end
end

-- Public API: Pop penultimate mark
function M.pop_penultimate_mark()
	local bufnr = vim.api.nvim_get_current_buf()
	local top = peek_stack(bufnr)

	if not top then
		notify("Mark ring empty", vim.log.levels.WARN)
		return
	end

	-- Jump to top of stack
	if jump_to_position(top) then
		-- Remove the entry from stack
		pop_from_stack(bufnr)
		notify("Popped to penultimate mark")
	end
end

-- Public API: Show mark ring state (for debugging)
function M.show_state()
	local bufnr = vim.api.nvim_get_current_buf()
	local stack = get_stack(bufnr)
	local mark_pos = get_mark_position(bufnr, config.mark_letter)
	local current_pos = get_current_position()

	local msg = string.format(
		"Cursor: L%d C%d | Mark '%s': %s | Stack size: %d",
		current_pos.line,
		current_pos.col,
		config.mark_letter,
		mark_pos and string.format("L%d C%d", mark_pos.line, mark_pos.col) or "not set",
		#stack
	)

	if #stack > 0 then
		msg = msg .. "\nStack (bottom to top):"
		for i, pos in ipairs(stack) do
			msg = msg .. string.format("\n  %d: L%d C%d", i, pos.line, pos.col)
		end
	end

	print(msg)
end

return M
