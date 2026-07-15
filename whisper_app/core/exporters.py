import json
import os


def format_timestamp(seconds: float, delimiter: str = ".", always_include_hours: bool = False) -> str:
    assert seconds >= 0, "non-negative timestamp expected"
    milliseconds = round(seconds * 1000.0)
    hours = milliseconds // 3600000
    milliseconds -= hours * 3600000
    minutes = milliseconds // 60000
    milliseconds -= minutes * 60000
    seconds_int = milliseconds // 1000
    milliseconds -= seconds_int * 1000
    hours_marker = f"{hours:02d}:" if always_include_hours or hours > 0 else ""
    return f"{hours_marker}{minutes:02d}:{seconds_int:02d}{delimiter}{milliseconds:03d}"


def save_result(file_path: str, result: dict, on_log=print) -> None:
    base_name = os.path.splitext(file_path)[0]
    segments = result["segments"]

    txt_path = f"{base_name}.txt"
    with open(txt_path, "w", encoding="utf-8") as f:
        for segment in segments:
            start = format_timestamp(segment["start"], always_include_hours=True)
            end = format_timestamp(segment["end"], always_include_hours=True)
            text = segment["text"].strip()
            f.write(f"[{start} --> {end}] {text}\n")
    on_log(f"Saved: {txt_path}")

    srt_path = f"{base_name}.srt"
    with open(srt_path, "w", encoding="utf-8") as f:
        for i, segment in enumerate(segments, start=1):
            start = format_timestamp(segment["start"], delimiter=",", always_include_hours=True)
            end = format_timestamp(segment["end"], delimiter=",", always_include_hours=True)
            text = segment["text"].strip()
            f.write(f"{i}\n{start} --> {end}\n{text}\n\n")
    on_log(f"Saved: {srt_path}")

    vtt_path = f"{base_name}.vtt"
    with open(vtt_path, "w", encoding="utf-8") as f:
        f.write("WEBVTT\n\n")
        for segment in segments:
            start = format_timestamp(segment["start"], delimiter=".", always_include_hours=False)
            end = format_timestamp(segment["end"], delimiter=".", always_include_hours=False)
            text = segment["text"].strip()
            f.write(f"{start} --> {end}\n{text}\n\n")
    on_log(f"Saved: {vtt_path}")

    json_path = f"{base_name}.json"
    with open(json_path, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=2, ensure_ascii=False)
    on_log(f"Saved: {json_path}")
