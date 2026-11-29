#!/usr/bin/env python3
"""
VOXERA Studio Recorder — Zero-Lag, Zero-Blur Hardware Screen & Audio Recorder
Powered by GPU Screen Recorder (Intel VAAPI) + PipeWire Audio.
"""
import os
import signal
import subprocess
import time
import tkinter as tk
from tkinter import ttk, messagebox

OUTPUT_DIR = os.path.expanduser("~/Videos/VOXERA_Recordings")
os.makedirs(OUTPUT_DIR, exist_ok=True)


class VoxeraRecorderApp:
    def __init__(self, root: tk.Tk):
        self.root = root
        self.root.title("VOXERA Studio Recorder (GPU VAAPI)")
        self.root.geometry("460x420")
        self.root.resizable(False, False)
        self.root.configure(bg="#0E141B")

        self.proc = None
        self.start_time = None
        self.current_file = None

        self._build_ui()

    def _build_ui(self):
        bg = "#0E141B"
        card = "#16202A"
        fg = "#F4F7FA"
        accent = "#00C896"

        header = tk.Frame(self.root, bg=bg, pady=14)
        header.pack(fill="x", padx=20)
        tk.Label(
            header, text="VOXERA Studio Recorder",
            font=("Sans", 16, "bold"), fg=fg, bg=bg
        ).pack(anchor="w")
        tk.Label(
            header, text="Intel VAAPI Hardware Encode • Zero Blur • PipeWire Audio",
            font=("Sans", 9), fg=accent, bg=bg
        ).pack(anchor="w", pady=(2, 0))

        form = tk.Frame(self.root, bg=card, padx=16, pady=14)
        form.pack(fill="both", expand=True, padx=20, pady=(0, 12))

        self.target_var = tk.StringVar(value="portal")
        self.fps_var = tk.StringVar(value="60")
        self.quality_var = tk.StringVar(value="ultra")
        self.codec_var = tk.StringVar(value="h264")
        self.audio_var = tk.StringVar(value="default_output")

        rows = [
            ("Capture Source", self.target_var, ["portal", "focused", "eDP-1"]),
            ("Framerate (FPS)", self.fps_var, ["60", "30", "120"]),
            ("Quality (Zero Blur)", self.quality_var, ["ultra", "very_high", "high"]),
            ("GPU Codec (VAAPI)", self.codec_var, ["h264", "hevc"]),
            ("Audio Capture", self.audio_var, [
                "default_output",
                "default_output|default_input",
                "default_input",
                "none",
            ]),
        ]
        for r_idx, (label, var, values) in enumerate(rows):
            tk.Label(form, text=label, fg=fg, bg=card, font=("Sans", 10)).grid(
                row=r_idx, column=0, sticky="w", pady=7
            )
            cb = ttk.Combobox(form, textvariable=var, values=values, state="readonly", width=24)
            cb.grid(row=r_idx, column=1, sticky="e", pady=7, padx=(12, 0))

        form.columnconfigure(0, weight=1)

        self.status_lbl = tk.Label(
            self.root, text="Ready • Saves to ~/Videos/VOXERA_Recordings",
            font=("Sans", 9), fg="#9FB3C8", bg=bg
        )
        self.status_lbl.pack(pady=(0, 8))

        btns = tk.Frame(self.root, bg=bg)
        btns.pack(fill="x", padx=20, pady=(0, 16))

        self.rec_btn = tk.Button(
            btns, text="● Start Recording", command=self.toggle_recording,
            bg="#E63946", fg="white", font=("Sans", 11, "bold"),
            relief="flat", padx=16, pady=10, cursor="hand2"
        )
        self.rec_btn.pack(side="left", fill="x", expand=True, padx=(0, 8))

        open_btn = tk.Button(
            btns, text="Open Folder", command=self.open_folder,
            bg="#243447", fg=fg, font=("Sans", 10),
            relief="flat", padx=14, pady=10, cursor="hand2"
        )
        open_btn.pack(side="right")

        self.root.protocol("WM_DELETE_WINDOW", self.on_close)

    def toggle_recording(self):
        if self.proc is None:
            self.start_recording()
        else:
            self.stop_recording()

    def start_recording(self):
        ts = time.strftime("%Y%m%d_%H%M%S")
        self.current_file = os.path.join(OUTPUT_DIR, f"voxera_rec_{ts}.mp4")

        cmd = [
            "flatpak", "run", "--command=gpu-screen-recorder",
            "com.dec05eba.gpu_screen_recorder",
            "-w", self.target_var.get(),
            "-f", self.fps_var.get(),
            "-q", self.quality_var.get(),
            "-k", self.codec_var.get(),
            "-ac", "aac",
            "-ab", "192k",
            "-bm", "qp",
            "-cr", "full",
            "-tune", "quality",
            "-encoder", "gpu",
            "-cursor", "yes",
            "-o", self.current_file,
        ]
        audio = self.audio_var.get()
        if audio != "none":
            cmd.extend(["-a", audio])

        try:
            self.proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
            self.start_time = time.monotonic()
            self.rec_btn.configure(text="■ Stop Recording", bg="#00C896", fg="#0E141B")
            self._tick_timer()
        except Exception as exc:
            messagebox.showerror("Recorder Error", str(exc))
            self.proc = None

    def _tick_timer(self):
        if self.proc is None:
            return
        if self.proc.poll() is not None:
            err = (self.proc.stderr.read() or b"").decode("utf-8", errors="ignore").strip()
            self.proc = None
            self.rec_btn.configure(text="● Start Recording", bg="#E63946", fg="white")
            self.status_lbl.configure(text="Stopped / Cancelled")
            if err and "canceled" not in err.lower():
                messagebox.showwarning("Recorder Notice", err[-300:])
            return
        elapsed = int(time.monotonic() - self.start_time)
        mm, ss = divmod(elapsed, 60)
        self.status_lbl.configure(text=f"● REC {mm:02d}:{ss:02d}  ({self.fps_var.get()} FPS • GPU VAAPI)")
        self.root.after(500, self._tick_timer)

    def stop_recording(self):
        if self.proc is not None:
            self.proc.send_signal(signal.SIGINT)
            try:
                self.proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.proc.terminate()
            self.proc = None
        self.rec_btn.configure(text="● Start Recording", bg="#E63946", fg="white")
        if self.current_file and os.path.exists(self.current_file):
            mb = os.path.getsize(self.current_file) / (1024 * 1024)
            self.status_lbl.configure(text=f"Saved {os.path.basename(self.current_file)} ({mb:.1f} MB)")
        else:
            self.status_lbl.configure(text="Recording stopped")

    def open_folder(self):
        subprocess.Popen(["xdg-open", OUTPUT_DIR], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def on_close(self):
        if self.proc is not None:
            self.stop_recording()
        self.root.destroy()


if __name__ == "__main__":
    root = tk.Tk()
    app = VoxeraRecorderApp(root)
    root.mainloop()
