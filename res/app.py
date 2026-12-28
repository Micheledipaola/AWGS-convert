# AWGS Convert - resources: tools/gsres.py res/app.py OUT en|it
# All the text of the program is in strings_xx.py; the numbers here are the
# ones that src/*.s use.
import os, runpy
S = runpy.run_path(os.path.join(os.path.dirname(__file__), 'strings_%s.py' % args[0]))['S']

tool_startup(0x4080,            # (for the tests' program only, src/test.s)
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

version(S['version'], S['short'], S['long'])
comment(1, S['long'] + " - MIT License")
alert(1, S['a_ndmem'])
alert(2, S['a_nd640'])
for i, k in enumerate(['a_cverr', 'a_cvbin', 'a_cvbad', 'a_cvsame', 'a_cvdone', 'a_cvloss',
		'a_cvnot', 'a_cvtab', 'a_cvmany', 'a_cvbig', 'a_cvkind', 'a_cvcalc']):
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
	label(88, 0, 124, S['s_conv'], 1, 30),
	label(122, 0, 124, S['s_copy'], 1, 20),
	label(8, LX, LX + S['title_w'], S['l_cvfile']),
	popup(35, 24, LX, 604, S['title_w'], S['l_cvfrom'], S['v_cvfrom'], 0x310),
	popup(36, 42, LX, 604, S['title_w'], S['l_cvto'], S['v_cvto'], 0x340),
	check(37, 61, LX, 604, S['c_cvjoin'], 0),
	label(78, LX, 604, S['s_cvnote'], 0, 20, number = 46),
	label(100, LX, 604, S['s_cvcp'], 0, 20, number = 38),  # with 850 and 437 only
	label(78, LX, 604, S['s_cvntab'], 0, 30, number = 47),
	popup(44, 42, LX, 604, S['title_w'], S['l_cvto'], S['v_cvtab'], 0x360),
	check(45, 61, LX, 604, S['c_cvhdr']),
	button(3, 128, LX, LX + S['help_w'], S['b_help'], key = 0x3F),
	button(2, 128, 390, 478, S['b_cancel'], key = 0x1B),
	button(1, 128, 490, 604, S['b_cvgo'], flag = 1, key = 0x0D),
	frame = 0x80A0)

# ---- the help and the credits ----
window(2, (26, 26, 196, 614), S['w_help'],
	label(7, 12, 576, S['s_help1'], bold = True),
	label(19, 12, 576, S['s_help'], 0, 50),
	label(71, 12, 576, S['s_cred1'], bold = True),
	label(82, 12, 576, S['s_cred'], 0, 70),
	button(1, 154, 476, 576, S['b_ok'], flag = 1, key = 0x0D),
	frame = 0x80A0)
