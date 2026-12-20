"""Run with WindVim installed: uv run --with pynvim python tests/check_context_menu.py."""
import os
import time
import pynvim

os.environ["NVIM_APPNAME"] = "windvim"
os.environ["LAZYVIM_LANGUAGE"] = "zh_CN"
n = pynvim.attach("child", argv=["nvim", "--embed", "-i", "NONE", "--cmd",
    'lua vim.api.nvim_create_autocmd("User",{pattern="LazyDone",once=true,'
    'callback=function() require("lazy.core.config").options.checker.enabled=false end})'])
n.ui_attach(105, 32, rgb=True, ext_linegrid=True)


def popup(keys="<Esc>"):
    n.api.input_mouse("right", "press", "", 0, 1, 8)
    time.sleep(0.12)
    n.input(keys)
    n.exec_lua('vim.rpcnotify(..., "done")', n.channel_id)
    rows = []
    while True:
        _, event, args = n.next_message()
        if event == "done":
            return "\n".join(rows)
        if event == "redraw":
            for kind, *updates in args:
                if kind == "grid_line":
                    for update in updates:
                        rows.append("".join(cell[0] * (cell[2] if len(cell) > 2 else 1) for cell in update[3]).strip())


def language(value):
    n.exec_lua('require("lazyvim_i18n").set_locale(..., {persist=false})', value)


def dismiss():
    n.input("<Esc>")
    time.sleep(0.08)


try:
    time.sleep(0.35)
    n.command("enew!")
    n.current.buffer[:] = ["a", "b", "c"]
    n.command("redraw!")
    original = n.funcs.menu_info("PopUp")["submenus"]
    text = popup()
    assert "Paste" not in text and "Select All" not in text
    assert all(t in text for t in ("检查", "粘贴", "全选", "鼠标教程"))
    assert "Inspect" not in text and "显示诊断" not in text
    mouse = (n.options["mouse"], n.options["mousemodel"])
    popup("<Down><Down><Down><Down><CR>")
    time.sleep(0.15)
    assert n.current.buffer.name.endswith("help-zh.txt"), n.current.buffer.name
    assert n.current.buffer.options["buftype"] == "help"
    assert "WindVim 鼠标教程" in n.current.buffer[0]
    language("en")
    assert n.current.buffer.name.endswith("help-en.txt"), n.current.buffer.name
    assert "WindVim Mouse Tutorial" in n.current.buffer[0]
    language("zh_CN")
    assert n.current.buffer.name.endswith("help-zh.txt")
    assert (n.options["mouse"], n.options["mousemodel"]) == mouse
    n.input("q")
    time.sleep(0.12)
    assert n.current.buffer[:] == ["a", "b", "c"]
    popup("<Down><Down><Down><CR>")
    time.sleep(0.1)
    assert n.funcs.mode() == "V" and {n.funcs.line("v"), n.funcs.line(".")} == {1, 3}
    text = popup()
    assert all(t in text for t in ("剪切", "复制", "删除"))
    dismiss()
    n.exec_lua('vim.diagnostic.set(vim.api.nvim_create_namespace("test"),0,{{lnum=0,col=0,message="test"},{lnum=1,col=0,message="test"}})')
    text = popup()
    assert all(t in text for t in ("显示诊断", "显示全部诊断", "配置诊断"))
    language("en")
    text = popup()
    assert "Inspect" in text and "Paste" in text and "检查" not in text
    assert "Mouse Tutorial" in text and "鼠标教程" not in text
    popup("<Down>" * 7 + "<CR>")
    time.sleep(0.15)
    assert n.current.buffer.name.endswith("help-en.txt"), n.current.buffer.name
    n.input("q")
    time.sleep(0.12)
    language("zh_CN")
    assert "鼠标教程" in popup()
    n.command("help windvim-mouse")
    assert n.current.buffer.name.endswith("help-zh.txt")
    n.command("help")
    assert n.current.buffer.name.endswith("help.txt")
    n.command("helpclose")
    n.exec_lua('require("lazyvim_i18n").teardown()')
    assert n.funcs.menu_info("PopUp")["submenus"] == original
    assert "Inspect" in popup()
    assert "help disable-mouse" in n.funcs.menu_info("PopUp.How-to disable mouse", "n")["rhs"]
    assert not n.eval("v:errmsg"), n.eval("v:errmsg")
    print("PASS: mouse tutorial, native popup, select all, visual actions, diagnostics, language switch and teardown")
finally:
    n.input("<Esc>")
    try:
        n.command("qa!")
    except EOFError:
        pass
    n.close()
