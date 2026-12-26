"""在 Huawei Phone 模拟器上录制《智宿联动》真实运行视频，并切分三段成员演示片段。

采帧由设备端 snapshot_display 循环完成（约 6~7 帧/秒，1260×2720 原始分辨率），
宿主机通过 uitest 注入点击/滑动/输入操作，录制结束后打包取回并编码为 MP4。
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import time

import cv2
from PIL import Image, ImageDraw, ImageFont

ROOT = r'D:\test\MyApplicationbigwork'
HDC = r'D:\DevEco Studio\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe'
FRAME_DIR = r'C:\Users\asus\AppData\Local\Temp\demo_frames'
VIDEO_DIR = os.path.join(ROOT, 'video')
FONT = r'C:\Windows\Fonts\msyh.ttc'


def hdc(args, timeout=30, capture=False):
    if capture:
        return subprocess.run([HDC] + args, capture_output=True, text=True, timeout=timeout)
    return subprocess.run([HDC] + args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=timeout)


def main():
    if os.path.exists(FRAME_DIR):
        shutil.rmtree(FRAME_DIR)
    os.makedirs(FRAME_DIR)
    os.makedirs(VIDEO_DIR, exist_ok=True)

    if '--keep-install' not in sys.argv:
        hdc(['uninstall', 'com.example.myapplicationbigwork'])
        hdc(['install', '-r', os.path.join(ROOT, 'entry', 'build', 'default', 'outputs', 'default',
                                           'entry-default-unsigned.hap')])

    hdc(['shell', 'aa start -a EntryAbility -b com.example.myapplicationbigwork'])
    time.sleep(2.5)

    start = time.time()
    marks = {}

    def mark(name):
        marks[name] = round(time.time() - start, 2)
        print(f'[{marks[name]:6.2f}s] {name}')

    def tap(x, y, wait=1.0):
        hdc(['shell', f'uitest uiInput click {x} {y}'])
        time.sleep(wait)

    def back(wait=1.2):
        tap(91, 246, wait)

    def key(code):
        hdc(['shell', f'uitest uiInput keyEvent {code}'])

    # 设备端连续采帧循环：最多 5000 帧，出现 stop_rec 即停止；独立 hdc 会话与界面操作并发
    hdc(['shell', 'rm -f /data/local/tmp/rec_*.jpeg /data/local/tmp/rec.tar /data/local/tmp/stop_rec'])
    capture_cmd = ('i=0; while [ $i -lt 5000 ] && [ ! -f /data/local/tmp/stop_rec ]; '
                   'do snapshot_display -f /data/local/tmp/rec_$i.jpeg >/dev/null 2>&1; i=$((i+1)); done')
    capture_proc = subprocess.Popen([HDC, 'shell', capture_cmd],
                                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    mark('home_show')
    time.sleep(3.0)

    # 刘永康：设备管理 + 环境模拟
    mark('b_start')
    tap(333, 1012, 2.4)          # 设备管理
    tap(1091, 760, 1.3)          # 智能灯开关
    tap(611, 1686, 1.6)          # 风扇 3 档
    tap(1091, 2020, 1.6)         # 空调开关
    back(1.6)
    tap(927, 1012, 2.4)          # 环境模拟
    tap(275, 1831, 0.7)          # 温度精确输入框
    for _ in range(10):
        key(2055)                # 删除原值
    hdc(['shell', 'uitest uiInput inputText 275 1831 45'])
    time.sleep(0.8)
    tap(1102, 2508, 0.9)         # 键盘「完成」
    tap(630, 2003, 2.4)          # 应用参数 → Toast 拒绝 45℃
    back(1.5)
    mark('b_end')

    # 陈宇航：规则管理
    mark('c1_start')
    tap(333, 1580, 2.4)          # 自动化规则
    tap(1109, 246, 2.4)          # + 新建
    back(1.0)
    back(1.4)
    mark('c1_end')

    # 宋旭：切换夜间场景 → 运行自动化 → 查看日志
    mark('a_start')
    tap(860, 1965, 2.8)          # 夜间休息模式
    tap(630, 1262, 3.4)          # 运行自动化
    tap(927, 1580, 2.6)          # 执行日志
    hdc(['shell', 'uitest uiInput swipe 630 2250 630 700 600'])
    time.sleep(1.5)
    tap(530, 449, 2.0)           # 冲突筛选
    tap(129, 449, 1.2)           # 全部
    back(1.5)
    mark('a_end')

    # 首页设备状态：向下滚动展示自动联动结果
    hdc(['shell', 'uitest uiInput swipe 630 2250 630 900 600'])
    time.sleep(2.2)
    hdc(['shell', 'uitest uiInput swipe 630 900 630 2250 600'])
    time.sleep(1.3)

    # 陈宇航：结束进程 → 重启恢复
    mark('restart_start')
    hdc(['shell', 'aa force-stop com.example.myapplicationbigwork'])
    time.sleep(1.6)
    hdc(['shell', 'aa start -a EntryAbility -b com.example.myapplicationbigwork'])
    time.sleep(4.2)
    mark('restored_home')
    time.sleep(1.4)
    tap(927, 1580, 2.4)          # 执行日志（重启后仍在）
    back(1.2)
    mark('end')

    # 停止设备端采帧并打包取回
    hdc(['shell', 'touch /data/local/tmp/stop_rec'])
    try:
        capture_proc.wait(timeout=15)
    except subprocess.TimeoutExpired:
        capture_proc.kill()
    total = time.time() - start
    count_out = hdc(['shell', 'cd /data/local/tmp && tar -cf rec.tar rec_*.jpeg && ls rec_*.jpeg | wc -l'],
                    capture=True).stdout
    count = int(count_out.strip().split()[-1]) if count_out.strip() else 0
    tar_local = os.path.join(FRAME_DIR, 'rec.tar')
    hdc(['file', 'recv', '//data/local/tmp/rec.tar', tar_local])
    with tarfile.open(tar_local, 'r') as tf:
        tf.extractall(FRAME_DIR)
    paths = [os.path.join(FRAME_DIR, f) for f in os.listdir(FRAME_DIR) if re.match(r'rec_\d+\.jpeg$', f)]
    paths.sort(key=lambda p: int(re.search(r'rec_(\d+)\.jpeg$', p).group(1)))
    n = len(paths)
    fps = max(1.0, n / total)
    print(f'frames={n} (device count={count}) duration={total:.2f}s fps={fps:.2f}')
    if n == 0:
        raise RuntimeError('no frames captured')

    cap_w, cap_h = 1260, 2720

    def title_card(lines):
        img = Image.new('RGB', (cap_w, cap_h), (24, 46, 102))
        d = ImageDraw.Draw(img)
        max_w = cap_w - 220

        def fit(text, start, minimum):
            size = start
            while size > minimum:
                font = ImageFont.truetype(FONT, size)
                box = d.textbbox((0, 0), text, font=font)
                if box[2] - box[0] <= max_w:
                    return font
                size -= 2
            return ImageFont.truetype(FONT, minimum)

        f1 = fit(lines[0], 86, 48)
        f2 = fit(lines[1], 42, 26)
        f3 = fit(lines[2], 42, 26)
        d.text((110, 980), lines[0], font=f1, fill=(255, 255, 255))
        d.text((112, 1130), lines[1], font=f2, fill=(190, 210, 255))
        d.text((112, 1210), lines[2], font=f3, fill=(160, 180, 220))
        path = os.path.join(FRAME_DIR, 'title.jpg')
        img.save(path, quality=92)
        return path

    def write_video(out_path, indices, title_lines, title_seconds=1.4):
        writer = cv2.VideoWriter(out_path, cv2.VideoWriter_fourcc(*'mp4v'), fps, (cap_w, cap_h))
        if writer.isOpened() is False:
            raise RuntimeError('VideoWriter open failed')
        card = cv2.imread(title_card(title_lines))
        for _ in range(int(fps * title_seconds)):
            writer.write(card)
        for i in indices:
            img = cv2.imread(paths[i])
            if img is not None:
                if img.shape[1] != cap_w or img.shape[0] != cap_h:
                    img = cv2.resize(img, (cap_w, cap_h))
                writer.write(img)
        writer.release()

    def idx_between(t0, t1):
        x0 = int(round(t0 * fps))
        x1 = int(round(t1 * fps))
        return [i for i in range(max(0, x0), min(n, x1))]

    full_path = os.path.join(VIDEO_DIR, 'demo-full.mp4')
    write_video(full_path, list(range(n)),
                ['智宿联动 · 运行演示', 'Huawei Phone 模拟器 · HarmonyOS 5.0.5', '启动 → 设备/环境 → 规则 → 联动 → 日志 → 重启恢复'])

    clip_a = os.path.join(VIDEO_DIR, 'part-a-rule-engine.mp4')
    write_video(clip_a, idx_between(marks['a_start'] - 0.3, marks['a_end'] + 0.2),
                ['宋旭（01）· 规则引擎与联动执行', '夜间场景 → 运行自动化 → 冲突判定与执行日志', '对应源码：features/engine/'])

    clip_b = os.path.join(VIDEO_DIR, 'part-b-device-environment.mp4')
    write_video(clip_b, idx_between(marks['b_start'] - 0.3, marks['b_end'] + 0.2),
                ['刘永康（02）· 设备管理与环境模拟', '设备手动控制 → 环境边界校验与越界拒绝', '对应源码：features/devices/、features/environment/'])

    clip_c = os.path.join(VIDEO_DIR, 'part-c-rule-storage-log.mp4')
    idx_c = idx_between(marks['c1_start'] - 0.3, marks['c1_end'] + 0.2) + \
        idx_between(marks['restart_start'] - 0.3, marks['end'] + 0.1)
    write_video(clip_c, idx_c,
                ['陈宇航（03）· 规则管理与持久化日志', '规则列表/新建 → 执行日志 → 结束进程后重启恢复', '对应源码：features/rules/、features/logs/、common/storage/'])

    info = {
        'recordedAt': time.strftime('%Y-%m-%d %H:%M:%S'),
        'device': 'Huawei_Phone (HarmonyOS 5.0.5 / API 17)',
        'resolution': '1260x2720',
        'durationSeconds': round(total, 2),
        'fps': round(fps, 2),
        'marks': marks,
        'clips': {
            'full': {'file': 'demo-full.mp4', 'durationSeconds': round(total + 1.4, 2)},
            'A': {'file': 'part-a-rule-engine.mp4',
                  'durationSeconds': round((marks['a_end'] - marks['a_start']) + 1.9, 2)},
            'B': {'file': 'part-b-device-environment.mp4',
                  'durationSeconds': round((marks['b_end'] - marks['b_start']) + 1.9, 2)},
            'C': {'file': 'part-c-rule-storage-log.mp4',
                  'durationSeconds': round((marks['c1_end'] - marks['c1_start']) +
                                           (marks['end'] - marks['restart_start']) + 2.3, 2)}
        }
    }
    with open(os.path.join(VIDEO_DIR, 'chapters.json'), 'w', encoding='utf-8') as fh:
        json.dump(info, fh, ensure_ascii=False, indent=2)
    print(json.dumps(info, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
