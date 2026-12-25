from .refused import RefusedError


class ConflictError(RefusedError):
    def __init__(self, path: str, reason: str) -> None:
        super().__init__(f"{path}: {reason}")
        self.path = path
