# Sphinx 설정 파일 (BNK Lab Guide)
import os

# ---- 프로젝트 정보 ----
project = "BNK Lab Guide"
author = "F5 Korea"
copyright = "2026, F5 Korea"
language = "ko"

# ---- 확장 / 소스 ----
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
suppress_warnings = ["myst.header"]   # 제목 단계 건너뜀(# 다음 ####) 경고 숨김

# ---- HTML 출력 ----
html_theme = "sphinx_rtd_theme"
html_logo = "assets/f5-logo-white.png"
html_favicon = "assets/f5-logo-red.png"
html_theme_options = {
    "navigation_depth": 3,
    "collapse_navigation": False,
}

# ---- PDF (LaTeX) 출력: 한글 ----
# 한국어는 단어 사이를 띄어 쓰므로 xeCJK 없이 fontspec + 한글 폰트만으로 조판할 수 있습니다.
# Read the Docs 서버: Noto Sans CJK KR(fonts-noto-cjk) / 내 Windows PC: 맑은 고딕
ON_RTD = os.environ.get("READTHEDOCS") == "True"
KO_FONT = "Noto Sans CJK KR" if ON_RTD else "Malgun Gothic"
KO_MONO = "Noto Sans Mono CJK KR" if ON_RTD else "Malgun Gothic"

latex_engine = "xelatex"
latex_use_xindy = False
latex_elements = {
    "papersize": "a4paper",
    "pointsize": "10pt",
    "polyglossia": "",
    "babel": "",
    "fontpkg": rf"""
\setmainfont{{{KO_FONT}}}
\setsansfont{{{KO_FONT}}}
\setmonofont{{{KO_MONO}}}[Scale=0.9]
""",
    "sphinxsetup": "verbatimwrapslines=true, verbatimforcewraps=true",
}

latex_documents = [
    (root_doc, "bnk-lab-guide.tex", "BNK Lab Guide", "F5 Korea", "manual"),
]
