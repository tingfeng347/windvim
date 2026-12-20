"""Run with WindVim installed: uv run --with pynvim python tests/check_save_confirm.py."""
from pathlib import Path
from tempfile import TemporaryDirectory
import os
import time
import pynvim

os.environ["NVIM_APPNAME"] = "windvim"
os.environ["LAZYVIM_LANGUAGE"] = "zh_CN"
n = pynvim.attach("child", argv=["nvim", "--embed", "-i", "NONE", "--cmd",
    'lua vim.api.nvim_create_autocmd("User",{pattern="LazyDone",once=true,'
    'callback=function() require("lazy.core.config").options.checker.enabled=false end})'])
n.ui_attach(155, 32, rgb=True, ext_linegrid=True)


def prompt(command, key):
    n.command(command, async_=True)
    time.sleep(0.2)
    n.input(key)
    time.sleep(0.1)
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
                        rows.append("".join(cell[0] * (cell[2] if len(cell) > 2 else 1) for cell in update[3]))


def popup(kind, title, expected, key="<Esc>"):
    calls = {
        "input": 'vim.ui.input({prompt=...,default="原文, 100%"},function(s) vim.g.answer=s end)',
        "select": 'vim.ui.select({"example","test"},{prompt=...},function() end)',
        "confirm": 'vim.ui.select({"No","Yes"},{prompt=...},function(s,i) vim.g.answer={s,i} end)',
    }
    n.exec_lua(calls[kind], title)
    for _ in range(25):
        time.sleep(0.05)
        rows = n.exec_lua("""
        local rows = {}
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          local cfg = vim.api.nvim_win_get_config(win)
          if cfg.relative ~= "" then
            for _, chunk in ipairs(cfg.title or {}) do table.insert(rows, chunk[1]) end
            vim.list_extend(rows, vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win),0,5,false))
          end
        end
        return table.concat(rows, "\\n")
        """)
        if expected in rows and (kind != "confirm" or "2. " in rows):
            break
    if key == "<Esc>":
        n.exec_lua('for _, p in ipairs(Snacks.picker.get({source="select"})) do p:close() end')
    else:
        n.input(key)
    time.sleep(0.1)
    assert expected in rows, (title, rows)
    return rows


def check_popups():
    for title, expected in [
        ('Add a new file or directory (directories end with a "/")', "新建文件或目录"),
        ("Copy to", "复制到"),
        ("New File Name: ", "新文件名"),
        ("New Name: ", "新名称"),
        ("New Branch Name", "新分支名称"),
        ("Enter time threshold in ms: ", "输入耗时阈值"),
        ("My own prompt", "My own prompt"),
    ]:
        popup("input", title, expected, "<CR>")
        assert n.vars["answer"] == "原文, 100%"

    for title, expected in [
        ("Select a session: ", "选择会话"),
        ("Code actions:", "代码操作"),
        ("Select remote to browse", "选择要浏览的远程仓库"),
        ("Select language:", "选择编程语言"),
        ("Select CLI tool:", "选择命令行工具"),
        ("Select a prompt", "选择提示词"),
        ("Select Copilot completion model:", "选择 Copilot 补全模型"),
        ("Select Trouble Mode:", "选择 Trouble 模式"),
    ]:
        popup("select", title, expected)

    for title, expected in [
        ("Delete 例, 100%.txt?", "确认删除「例, 100%.txt」"),
        ("Move 2 files to demo?", "确认将 2 个文件移动到「demo」"),
        ('Delete branch "fix/test"?', "确认删除分支「fix/test」"),
        ("Discard changes to 2 files?", "确认放弃对 2 个文件的修改"),
        ("Discard changes to `test.txt`?", "确认放弃对「test.txt」的修改"),
    ]:
        rows = popup("confirm", title, expected, "<CR>")
        assert "1. 否" in rows and "2. 是" in rows
        assert n.vars["answer"] == ["No", 1]
    popup("confirm", "Delete test?", "确认删除", "<Down><CR>")
    assert n.vars["answer"] == ["Yes", 2]
    assert "1. No" in popup("confirm", "Custom question?", "Custom question?")


try:
    time.sleep(0.4)
    n.command("enew!")
    check_popups()
    n.current.buffer[:] = ["hello hello"]
    text = prompt("s/hello/示例/gc", "a")
    assert "替换为「示例」" in text and "(a)全部" in text
    assert n.current.buffer[:] == ["示例 示例"]
    text = prompt('call confirm("Replace matches with empty string?", "&yes\\n&cancel")', "c")
    assert "将匹配内容替换为空字符串" in text and "(c)取消" in text
    n.command("bdelete!")
    with TemporaryDirectory() as folder:
        for index, key in enumerate(("c", "n", "y", "<CR>")):
            path = Path(folder) / f"例, test{index}.txt"
            path.write_text("old\n")
            n.command("edit " + n.funcs.fnameescape(str(path)))
            n.current.buffer[:] = ["new"]
            buf = n.current.buffer
            text = prompt("lua Snacks.bufdelete()", key)
            assert "确认" in text and f"是否保存对「{path}」的更改？" in text
            assert all(t in text for t in ("[Y]保存", "(N)不保存", "(C)取消"))
            assert "Save changes to" not in text
            assert path.read_text() == ("new\n" if key in ("y", "<CR>") else "old\n")
            if key == "c":
                assert n.current.buffer == buf and buf.options["modified"]
                assert "确认" in prompt("confirm bdelete", "c")
                n.command("bdelete!")
            else:
                assert not n.funcs.buflisted(buf.number)

        for name in ("first", "second"):
            n.command("enew!")
            n.command("file " + n.funcs.fnameescape(str(Path(folder) / name)))
            n.current.buffer[:] = ["unsaved"]
        text = prompt("confirm qall", "c")
        assert "(A)全部保存" in text and "(D)全部放弃" in text
        assert n.current.buffer.options["modified"]
        n.command("bdelete!")
        n.command("enew!")
        n.current.buffer[:] = ["unsaved"]
        for locale in ("en", "zh_CN", "zh_CN"):
            n.exec_lua('require("lazyvim_i18n").set_locale(..., {persist=false})', locale)
            text = prompt("lua Snacks.bufdelete()", "c")
            if locale == "en":
                popup("input", "New Name: ", "New Name", "<CR>")
                assert "2. Yes" in popup("confirm", "Delete test?", "Delete test?")
                assert "Confirm" in text and "Save changes to" in text
            else:
                assert "确认" in text and "未命名缓冲区" in text
        assert "Custom question" in prompt('call confirm("Custom question", "&Yes\\n&No")', "n")
        n.exec_lua('require("lazyvim_i18n").teardown()')
        text = prompt("lua Snacks.bufdelete()", "c")
        assert "Confirm" in text and "Save changes to" in text
        assert not n.eval("v:errmsg"), n.eval("v:errmsg")
        print("PASS: input, selection, replacement, multi-file and single save prompts, paths, Y/N/C/Enter, language switch and teardown")
finally:
    try:
        n.command("qa!")
    except EOFError:
        pass
    n.close()
