"""Connects ShotTrack to the render farm."""
from vendor.framehooks import client


def connect(host):
    return client.FarmClient(host)
