from PySide6.QtWidgets import QMainWindow, QListWidget


class MainWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Render list")
        self.renders = QListWidget()
        self.setCentralWidget(self.renders)

    def add_render(self, path):
        self.renders.addItem(path)
