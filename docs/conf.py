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
# Read the Docs 서버에서는 Noto 폰트, 내 Windows PC에서는 맑은 고딕을 사용
CJK_FONT = "Noto Sans CJK KR" if os.environ.get("READTHEDOCS") else "Malgun Gothic"
CJK_MONO = "Noto Sans Mono CJK KR" if os.environ.get("READTHEDOCS") else "Malgun Gothic"

latex_engine = "xelatex"          # 한글(유니코드) 처리를 위해 XeLaTeX 사용
latex_use_xindy = False
latex_elements = {
    "papersize": "a4paper",
    "pointsize": "10pt",
    "polyglossia": "",            # 언어 패키지를 끄고 xeCJK가 한글을 처리하도록 함
    "babel": "",
    "fontpkg": rf"""
\usepackage{{xeCJK}}
\setCJKmainfont{{{CJK_FONT}}}
\setCJKsansfont{{{CJK_FONT}}}
\setCJKmonofont{{{CJK_MONO}}}
\xeCJKsetup{{CJKspace=true}}
""",
}

latex_documents = [
    (root_doc, "bnk-lab-guide.tex", "BNK Lab Guide", "F5 Korea", "manual"),
]
