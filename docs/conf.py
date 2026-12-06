# ---- PDF (LaTeX) 출력: 한글 ----
import os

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