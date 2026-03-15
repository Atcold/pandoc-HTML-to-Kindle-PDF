# HTML to Kindle PDF

Convert Michael Nielsen's essay [Augmenting Long-term Memory](http://augmentingcognition.com/ltm.html) into a Kindle-ready PDF, preserving sidenotes as footnotes.

## Motivation

The essay uses margin sidenotes extensively. Printing the page directly to PDF clips them. The fix is to export through pandoc to LaTeX, convert sidenotes to footnotes, then typeset for Kindle's screen dimensions.

## Prerequisites

- [`pandoc`](https://pandoc.org) — fetches the URL and converts HTML → LaTeX
- LaTeX

On macOS with Homebrew:

```bash
brew install pandoc
# XeLaTeX ships with MacTeX: https://www.tug.org/mactex/
```

## Steps to reproduce

### 1. Fetch and convert to LaTeX

pandoc can fetch the URL directly:

```bash
pandoc "https://augmentingcognition.com/ltm.html" --pdf-engine=xelatex -o ltm_raw.tex
```

### 2. Apply systematic transformations

```bash
sed \
  -e "s/\\\\textquotesingle/'/g" \
  -e 's/\*{\*/\\sn{/g' \
  -e 's/\\subsubsection{/@SUBSUB@{/g' \
  -e 's/\\subsection{/\\section{/g' \
  -e 's/@SUBSUB@{/\\subsection{/g' \
  -e 's/\\section{Augmenting Long-term Memory}/\\doctitle{Augmenting Long-term Memory}/g' \
  ltm_raw.tex > ltm.tex
```

What each substitution does:

| Pattern | Replacement | Count | Reason |
|---|---|---|---|
| `\textquotesingle` | `'` | 462 | pandoc escapes apostrophes; restore as literals |
| `*{*` | `\sn{` | 42 | sidenotes → footnotes via custom macro |
| `\subsubsection{` | `\subsection{` | many | promote heading levels (article has no `\section`) |
| `\subsection{` | `\section{` | many | same |
| `\section{Augmenting…}` | `\doctitle{Augmenting…}` | 1 | title uses custom display macro |

> **Note:** The `@SUBSUB@` temp marker prevents the `\subsubsection` → `\subsection` replacement from being immediately re-matched by the next `\subsection` → `\section` rule.

### 3. Manual edits to `ltm.tex`

A few things need hand-editing near the top of the file:

- **Remove the sidebar block** — pandoc captures the "Related Resources" sidebar; delete the `\protect\phantomsection\label{container}` … `}` block
- **Simplify the author line** — remove the Y Combinator Research affiliation
- **Wrap the author photo** — add `\noindent\begin{center}` / `\end{center}` around the author `\href{…}{\includegraphics{…}}` line
- **Fix the CC licence image** — pandoc leaves it as an external URL; replace with the local path:
  ```
  http://i.creativecommons.org/l/by-nc/3.0/88x31.png  →  assets/cc_by_nc.png
  ```
- **Force the Jones 2011 figure to full width** — add `width=\linewidth` to that `\includegraphics`:
  ```latex
  \pandocbounded{\includegraphics[width=\linewidth,keepaspectratio]{assets/Jones_figure2011a.png}}
  ```
- **Fix inline math** — pandoc renders the Robertson-Walker metric formula using `\emph` + `\textsuperscript`; replace with proper LaTeX math:
  ```latex
  % before
  \emph{dr\textsuperscript{2}}                    → \(dr^2\)
  \emph{dr\textsuperscript{2}/(1-kr\^{}2)}        → \({dr^2}/{1-kr^2}\)
  ```

### 4. Download assets

All images are already referenced under `assets/` by pandoc, except the CC badge which was fetched manually:

```bash
mkdir -p assets
wget -P assets \
  http://augmentingcognition.com/assets/Michael_Nielsen_Web_Small.jpg \
  http://augmentingcognition.com/assets/Anki_question.png \
  http://augmentingcognition.com/assets/Anki_answer.png \
  http://augmentingcognition.com/assets/Ebbinghaus.png \
  http://augmentingcognition.com/assets/Ebbinghaus_repeat.png \
  http://augmentingcognition.com/assets/EmilyHareHowl.png \
  http://augmentingcognition.com/assets/Jones_figure2011a.png \
  http://i.creativecommons.org/l/by-nc/3.0/88x31.png
mv assets/88x31.png assets/cc_by_nc.png
```

### 5. Build the PDF

```bash
./build.sh
```

This runs `latexmk -xelatex` with `main.tex` as the entry point, placing build artefacts in `build/` and copying the final `ltm.pdf` to the project root.

## File structure

```
.
├── main.tex        # Document wrapper: Kindle geometry, custom macros
├── ltm.tex         # Pandoc-generated + post-processed body
├── ltm_raw.tex     # Raw pandoc output (before transformations)
├── ltm.patch       # Diff capturing all manual edits (ltm_raw.tex → ltm.tex)
├── assets/         # Downloaded images
├── build/          # latexmk output directory
├── build.sh        # One-command build script
└── ltm.pdf         # Final Kindle-ready PDF
```

## Key settings in `main.tex`

| Setting | Value | Purpose |
|---|---|---|
| `paperwidth` / `paperheight` | 3.6 in × 4.8 in | Kindle screen size |
| Margins | 0.1 in all sides | Maximise reading area |
| `\sn{#1}` | `\footnote{#1}` | Sidenotes → footnotes |
| `\pagestyle{empty}` | — | No page numbers |
| `\emergencystretch=3em` | — | Prevent overfull boxes |
| `fontspec` + XeLaTeX | — | System font support |
