export function normalizeCallType(type: unknown): "audio" | "video" {
  return type === "video" ? "video" : "audio";
}

export function formatCallDuration(seconds: number): string {
  const safe = Number.isFinite(seconds) ? Math.max(0, Math.floor(seconds)) : 0;
  const minutes = Math.floor(safe / 60);
  const remainder = safe % 60;
  return `${String(minutes).padStart(2, "0")}:${String(remainder).padStart(2, "0")}`;
}

export function callSystemMessageText(
  status: string,
  durationSeconds: number | null,
  type: string = "audio",
): string {
  const isVideo = type === "video";
  if (status === "ended" && durationSeconds != null) {
    return `${isVideo ? "Video" : "Audio"} call • ${formatCallDuration(durationSeconds)}`;
  }
  return isVideo ? "Missed video call" : "Missed audio call";
}
