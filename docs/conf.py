# Sphinx 설정 파일
project = "BNK Lab Guide"
author = "F5 Korea"
copyright = "2026, F5 Korea"
language = "ko"

extensions = [
    "myst_parser",          # Markdown(.md) 지원
]

source_suffix = {
    ".rst": "restructuredtext",
    ".md": "markdown",
}

root_doc = "index"
exclude_patterns = ["_build", "images/*.md", "**/*.pptx"]

myst_enable_extensions = ["colon_fence", "deflist", "html_image"]
myst_heading_anchors = 3
suppress_warnings = ["myst.header"]   # 제목 단계를 건너뛸 때(# 다음 ####) 나는 경고 숨김

html_theme = "sphinx_rtd_theme"
html_logo = "assets/f5-logo-white.png"
html_favicon = "assets/f5-logo-red.png"
html_theme_options = {
    "navigation_depth": 3,
    "collapse_navigation": False,
}