"""framehooks v3.2: render farm client (upstream, unmodified)."""


class FarmClient:
    def __init__(self, host):
        self.host = host
        self._frame_done_hooks = []

    def register_frame_done_hook(self, callback):
        """Extension point: callback(job, frame, output_path) runs after each finished frame."""
        self._frame_done_hooks.append(callback)

    def _on_frame_done(self, job, frame, output_path):
        for hook in self._frame_done_hooks:
            hook(job, frame, output_path)
