-- Rex configuration, migrated from tmux, Ghostty and iTerm2.
-- tmux source: ~/.config/tmux/tmux.conf (prefix ctrl+s)

local P = "ctrl+s>"
local TERMINAL = "com.superlogical.terminal"

-- Prefix ---------------------------------------------------------------------
rex.bind(P .. "ctrl+s", "pane.send_key", { key = "ctrl+s" })

-- Panes ----------------------------------------------------------------------
rex.bind(P .. "x", "pane.close") -- kill-pane
rex.bind(P .. "\\", "pane.split", { direction = "right" }) -- split -h
rex.bind(P .. "-", "pane.split", { direction = "down" }) -- split -v
rex.bind(P .. "shift+5", "pane.split", { direction = "right" }) -- % (tmux default)
rex.bind(P .. "shift+'", "pane.split", { direction = "down" }) -- " (tmux default)
rex.bind(P .. "h", "pane.focus", { direction = "left" })
rex.bind(P .. "k", "pane.focus", { direction = "up" })
rex.bind(P .. "l", "pane.focus", { direction = "right" })
rex.bind(P .. "left", "pane.focus", { direction = "left" }) -- tmux defaults
rex.bind(P .. "right", "pane.focus", { direction = "right" })
rex.bind(P .. "up", "pane.focus", { direction = "up" })
rex.bind(P .. "down", "pane.focus", { direction = "down" })
rex.bind(P .. "z", "pane.zoom")
rex.bind(P .. "b", "pane.move_to_new_tab") -- break-pane
rex.bind(P .. "shift+1", "pane.move_to_new_tab") -- ! (tmux default)
rex.bind(P .. "j", "pane.move_to_tab") -- join-pane prompt

rex.bind("shift+left", "pane.resize", { amount = 2, direction = "left" })
rex.bind("shift+right", "pane.resize", { amount = 2, direction = "right" })
rex.bind("shift+down", "pane.resize", { amount = 1, direction = "down" })
rex.bind("shift+up", "pane.resize", { amount = 1, direction = "up" })
rex.bind("ctrl+left", "pane.resize", { amount = 10, direction = "left" })
rex.bind("ctrl+right", "pane.resize", { amount = 10, direction = "right" })
rex.bind("ctrl+down", "pane.resize", { amount = 5, direction = "down" })
rex.bind("ctrl+up", "pane.resize", { amount = 5, direction = "up" })

-- vim-tmux-navigator: ctrl+h/j/k/l move between panes unless vim is in front.
-- Same test as tmux's is_vim: g?(view|n?vim?x?)(diff)?
local VIM = {
	view = true,
	vi = true,
	vim = true,
	vix = true,
	vimx = true,
	nvi = true,
	nvim = true,
	nvix = true,
	nvimx = true,
}

local function vimlike(name)
	if not name then
		return false
	end
	name = (name:match("([^/]+)$") or name):gsub("^%-", ""):gsub("diff$", "")
	return VIM[name] or (name:sub(1, 1) == "g" and VIM[name:sub(2)]) or false
end

local function vim_in_front(block_id)
	local p = rex.block.call(TERMINAL, "process", { block_id = block_id })
	local fg = p and p.foreground
	return fg ~= nil and (vimlike(fg.argv0) or vimlike(fg.name) or vimlike(fg.invoked_path))
end

for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	rex.bind("ctrl+" .. key, function(ctx)
		if vim_in_front(ctx.block_id) then
			return false
		end -- let vim have the key
		rex.session.focus_direction({ direction = dir, wrap = true })
		return true
	end)
end

-- Floating panes (closest thing to tmux display-popup).
rex.bind(P .. "f", "pane.new_floating") -- new floating shell
rex.bind(P .. "shift+f", "pane.float") -- float this pane

-- Moving a pane one step (swapping with its neighbour) uses Rex's default
-- alt+shift+cmd+arrow keys.

-- prefix s: pick another pane in this tab and swap places with it
-- (tmux: display-panes 'swap-pane -t %%').
local function collect_tiled(node, out)
	if not node then
		return
	end
	if node.block_id then
		out[#out + 1] = { block_id = node.block_id, rect = node.rect }
	elseif node.split then
		collect_tiled(node.split.before, out)
		collect_tiled(node.split.after, out)
	end
end

local function position(rect)
	if not rect then
		return ""
	end
	local cx, cy = rect[1] + rect[3] / 2, rect[2] + rect[4] / 2
	local v = (rect[4] < 0.99) and (cy < 0.5 and "top" or "bottom") or nil
	local h = (rect[3] < 0.99) and (cx < 0.5 and "left" or "right") or nil
	if v and h then
		return v .. " " .. h
	end
	return v or h or ""
end

local function pane_name(block_id)
	local t = rex.block.call(TERMINAL, "title", { block_id = block_id })
	local p = rex.block.call(TERMINAL, "pwd", { block_id = block_id })
	local title = t and t.title ~= "" and t.title or nil
	local dir = p
		and p.pwd
		and p.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(h)
			return string.char(tonumber(h, 16))
		end)
	local home = os.getenv("HOME")
	if dir and home and dir:sub(1, #home) == home then
		dir = "~" .. dir:sub(#home + 1)
	end
	return title or dir or "pane", title and dir or nil
end

rex.action({
	name = "pane_swap_pick",
	title = "Swap Pane With…",
	run = function(ctx)
		local view, err = rex.session.view({})
		if view == nil then
			error(err, 0)
		end
		local window
		for _, w in ipairs(view.windows or {}) do
			if w.window_id == view.active_window_id then
				window = w
			end
		end
		local panes = {}
		for _, layer in ipairs(window and window.layers or {}) do
			if layer.kind == "tiled" then
				collect_tiled(layer.layout, panes)
			end
		end
		local items = {}
		for _, pane in ipairs(panes) do
			if pane.block_id ~= ctx.block_id then
				local name, dir = pane_name(pane.block_id)
				items[#items + 1] = { id = pane.block_id, title = name, subtitle = dir, detail = position(pane.rect) }
			end
		end
		if #items == 0 then
			error("no other pane in this tab", 0)
		end
		local other = rex.ui.pick({ title = "Swap pane with", items = items })
		if other then
			local ok, serr = rex.session.swap_blocks({ block_id = ctx.block_id, other_block_id = other })
			if ok == nil then
				error(serr, 0)
			end
		end
	end,
})
rex.bind(P .. "s", "pane_swap_pick")

-- Tabs (tmux windows) -------------------------------------------------------
rex.bind(P .. "c", "client.tab.new") -- new-window
rex.bind(P .. ",", "client.tab.rename")
rex.bind(P .. "n", "client.tab.next")
rex.bind(P .. "p", "client.tab.previous")
rex.bind(P .. "shift+,", "client.tab.move.backward") -- < swap-window -t -1
rex.bind(P .. "shift+.", "client.tab.move.forward") -- > swap-window -t +1
for i = 1, 9 do -- base-index 1
	rex.bind(P .. i, "client.tab.goto", { index = i })
end

-- Copy mode (vi keys are Rex's default; v / ctrl+v / y / enter already match) -
rex.bind(P .. "[", "pane.copy_mode.enter")
rex.bind(P .. "shift+p", "pane.paste") -- P paste-buffer

-- Misc -----------------------------------------------------------------------
rex.bind(P .. "r", "client.config.reload")

-- Sessions ---------------------------------------------------------------------
-- Session history for prefix L (tmux switch-client -l). Rex doesn't tell the
-- config when you switch sessions, so the session-switching keys below note
-- the session you're leaving. A click in the sidebar isn't seen.
local current_session, last_session

local function note_session(session_id)
	if session_id and session_id ~= current_session then
		last_session, current_session = current_session, session_id
	end
end

-- An action that notes the current session, then does the usual Rex action.
-- It must be a rex.action using rex.client.queue: rex.client.perform from a
-- key handler waits on the same client that is waiting on the handler, so
-- the key silently does nothing.
local function noting(action, title)
	local name = "noting_" .. action:gsub("%.", "_")
	rex.action({
		name = name,
		title = title,
		category = "Sessions",
		run = function(ctx)
			note_session(ctx.session_id)
			rex.client.queue(action)
		end,
	})
	return name
end

local switch = noting("session.switch", "Change Session (Remember for Last Session)…")
rex.bind("cmd+k", switch) -- Rex default: pick a session
rex.bind(P .. "ctrl+j", switch) -- pick a session
rex.bind(P .. "shift+c", "session.new") -- new session (rename with prefix $)
rex.bind(P .. "shift+4", "session.rename") -- $
rex.bind(P .. "shift+9", noting("session.previous", "Previous Session (Remember for Last Session)")) -- (
rex.bind(P .. "shift+0", noting("session.next", "Next Session (Remember for Last Session)")) -- )
rex.bind(P .. "o", "session.collapse_others") -- only this session open in the sidebar

-- prefix L: back to the last session, like tmux. Press again to toggle.
rex.action({
	name = "session_last",
	title = "Last Session",
	run = function(ctx)
		note_session(ctx.session_id)
		local target = last_session
		local list = rex.call("session.list")
		local exists = false
		for _, s in ipairs(list and list.sessions or {}) do
			exists = exists or s.session_id == target
		end
		-- No last session yet: do nothing. An error() here would show a notice
		-- that stays until dismissed.
		if not exists then
			last_session = nil
			return
		end
		last_session, current_session = current_session, target
		rex.client.queue("session.select", { session_id = target })
	end,
})
rex.bind(P .. "shift+l", "session_last")
-- prefix ctrl+b: session named after the focused pane's directory, started there
-- (like `sesh connect $PWD` in tmux). Switches to it if it already exists,
-- then closes the split it was pressed in.
local function session_for_dir(dir)
	local label = (dir:gsub("/+$", ""):match("([^/]+)$") or dir):gsub("[.:]", "_")
	local list, err = rex.call("session.list")
	if list == nil then
		error(err, 0)
	end
	for _, s in ipairs(list.sessions or {}) do
		if s.label == label then
			return s.session_id
		end
	end
	local created, cerr = rex.call("session.create", {
		label = label,
		initial_windows = {
			{ layout = rex.layout.block({ flavor = "com.superlogical.terminal.shell", options = { cwd = dir } }) },
		},
	})
	if created == nil then
		error(cerr, 0)
	end
	return created.session_id
end

rex.action({
	name = "session_from_cwd",
	title = "Session for Current Directory",
	run = function(ctx)
		local r, err = rex.block.call(TERMINAL, "pwd", { block_id = ctx.block_id })
		if r == nil or not r.pwd then
			error(err or "pane has no working directory", 0)
		end
		local dir = r.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(h)
			return string.char(tonumber(h, 16))
		end)
		local target = session_for_dir(dir)
		note_session(ctx.session_id)
		note_session(target)
		rex.client.queue("session.select", { session_id = target })
		-- Close the split we came from, but never the last pane of a tab
		-- (keep_last) and not when we were already in that session.
		if target ~= ctx.session_id then
			rex.call("block.close", { session_id = ctx.session_id, block_id = ctx.block_id, keep_last = true })
		end
	end,
})
rex.bind(P .. "ctrl+b", "session_from_cwd")

-- Ghostty (~/.config/ghostty/config) -------------------------------------------
rex.bind("alt+b", "pane.send_key", { key = "alt+b" })
rex.bind("alt+f", "pane.send_key", { key = "alt+f" })
rex.bind("alt+d", "pane.send_key", { key = "alt+d" })
rex.bind("alt+.", "pane.send_key", { key = "alt+." })
rex.bind("ctrl+6", "pane.send_key", { key = "ctrl+shift+6" })
