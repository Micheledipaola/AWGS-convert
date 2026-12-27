# AWGS Convert - resources: tools/gsres.py res/app.py OUT en|it
# All the text of the program is in strings_xx.py; the numbers here are the
# ones that src/*.s use.
import os, runpy
S = runpy.run_path(os.path.join(os.path.dirname(__file__), 'strings_%s.py' % args[0]))['S']

tool_startup(0x4080,         # 640 mode, QuickDraw II fast port aware
	(3, 0x0100),    # Misc Tools
	(4, 0x0100),    # QuickDraw II
	(5, 0x0100),    # Desk Manager
	(6, 0x0100),    # Event Manager
	(10, 0x0100),   # SANE
	(11, 0x0100),   # Integer Math
	(14, 0x0100),   # Window Manager
	(15, 0x0100),   # Menu Manager
	(16, 0x0100),   # Control Manager
	(18, 0x0100),   # QuickDraw II Auxiliary
	(20, 0x0100),   # LineEdit
	(21, 0x0100),   # Dialog Manager
	(23, 0x0100))   # Standard File

menu_bar(
	menu(1, S['m_apple'],
		item(S['i_about'], id = 0x0100, divider = True)),
	menu(2, S['m_file'],
		item(S['i_conv'], S['k_conv'], id = 0x0101, divider = True),
		item(S['i_close'], "Ww", id = 255, divider = True),
		item(S['i_quit'], "Qq", id = 0x0102)),
	menu(3, S['m_edit'],
		item(S['i_undo'], "Zz", id = 250, divider = True),
		item(S['i_cut'], "Xx", id = 251),
		item(S['i_copy'], "Cc", id = 252),
		item(S['i_paste'], "Vv", id = 253),
		item(S['i_clear'], id = 254)))

version(S['version'], S['short'], S['long'])
comment(1, S['long'] + " - MIT License")
alert(1, S['a_about'])
for i, k in enumerate(['a_cverr', 'a_cvbin', 'a_cvbad', 'a_cvsame', 'a_cvdone', 'a_cvloss',
		'a_cvnot', 'a_cvtab', 'a_cvmany', 'a_cvbig']):
	alert(3 + i, S[k])
string(0x1007, S['p_cvin'])
string(0x1008, S['p_cvout'])
for i, s in enumerate(S['ext']):        # the ends of the new files' names
	string(0x1100 + i, s)
for i, s in enumerate(S['kinds']):      # files that cannot be read
	string(0x1120 + i, s)
for i, k in enumerate(['x_field', 'x_sheet', 'x_paper', 'x_na', 'x_err']):
	string(0x1130 + i, S[k])        # words that go into the files

# ---- the window ----
edit_default(0x1005)
LX = 132
window(1, (34, 12, 184, 628), S['w_conv'],
	label(74, 0, 124, S['s_name'], 1),
	label(88, 0, 124, S['s_conv'], 1, 20),
	label(8, LX, LX + S['title_w'], S['l_cvfile']),
	popup(35, 24, LX, 604, S['title_w'], S['l_cvfrom'], S['v_cvfrom'], 0x310),
	popup(36, 42, LX, 604, S['title_w'], S['l_cvto'], S['v_cvto'], 0x340),
	check(37, 61, LX, 604, S['c_cvjoin'], 0),
	label(78, LX, 604, S['s_cvnote'], 0, 20, number = 46),
	label(100, LX, 604, S['s_cvcp'], 0, 20, number = 38),  # with 850 and 437 only
	label(78, LX, 604, S['s_cvntab'], 0, 30, number = 47),
	popup(44, 42, LX, 604, S['title_w'], S['l_cvto'], S['v_cvtab'], 0x360),
	check(45, 61, LX, 604, S['c_cvhdr']),
	button(2, 128, 390, 478, S['b_cancel'], key = 0x1B),
	button(1, 128, 490, 604, S['b_cvgo'], flag = 1, key = 0x0D),
	frame = 0x80A0)
