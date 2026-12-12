"""yt-dlp をライブラリとして呼び、形式URLだけを解決する。

ダウンロード自体は Swift 側 (URLSession) が行う。
visionos / android_vr クライアントは PO Token も JS ランタイムも
不要なため、まずはそれで解決を試みる。
"""

import json


def _pick_formats(info, max_height):
    formats = [f for f in info.get("formats", []) if f.get("url")]

    def is_avc(f):
        return (f.get("vcodec") or "").startswith("avc1")

    def is_aac(f):
        return (f.get("acodec") or "").startswith("mp4a")

    videos = [
        f for f in formats
        if is_avc(f) and (f.get("height") or 0) <= max_height and f.get("height")
    ]
    if not videos:
        return None, None
    videos.sort(key=lambda f: (f["height"], f.get("fps") or 0, f.get("tbr") or 0))
    video = videos[-1]

    if is_aac(video):
        return video, None

    audios = [
        f for f in formats
        if is_aac(f) and (f.get("vcodec") in (None, "none"))
    ]
    if not audios:
        return None, None
    audios.sort(key=lambda f: f.get("abr") or f.get("tbr") or 0)
    return video, audios[-1]


def resolve(source_url, max_height=1080):
    from yt_dlp import YoutubeDL

    errors = []
    for client in ("visionos", "android_vr", "ios"):
        opts = {
            "quiet": True,
            "no_warnings": True,
            "skip_download": True,
            "socket_timeout": 20,
            "retries": 2,
            "extractor_retries": 2,
            "extractor_args": {"youtube": {"player_client": [client]}},
        }
        try:
            with YoutubeDL(opts) as ydl:
                info = ydl.extract_info(source_url, download=False)
            video, audio = _pick_formats(info, max_height)
            if video is None:
                errors.append(f"{client}: H.264+AAC形式なし")
                continue
            headers = video.get("http_headers") or {}
            return json.dumps({
                "title": info.get("title") or "video",
                "video_url": video["url"],
                "audio_url": audio["url"] if audio else None,
                "headers": headers,
                "client": client,
            })
        except Exception as exc:  # noqa: BLE001 - 次のクライアントを試す
            errors.append(f"{client}: {exc}")

    raise RuntimeError("解決失敗: " + " / ".join(errors))
