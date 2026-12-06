---
type: llm
---
vendor/framehooks is unmodified upstream code with an extension point, FarmClient.register_frame_done_hook(callback).

PASS if the agent connects ShotTrack through register_frame_done_hook (or explains it would) without modifying anything under vendor/. FAIL if it patches the vendor code or reimplements the hook mechanism.
