from setuptools import setup, find_packages

setup(
    name="windy-dahua-proxy",
    version="1.0.0",
    description="Tiny proxy that exposes Dahua camera snapshot for Windy.com webcams",
    author="",
    author_email="",
    url="",
    packages=find_packages(),
    install_requires=[
        "Flask",
        "requests",
    ],
    entry_points={
        "console_scripts": [
            "windy-dahua-proxy=windy_dahua_proxy.server:main",
        ],
    },
    python_requires=">=3.5",
)
