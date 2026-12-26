"""paper.typ -> paper PDF."""
import pathlib, sys, typst
H = pathlib.Path(__file__).parent
typst.compile(H / "paper.typ", output=H / "Designing-for-the-Thickest-Air.pdf", root=H)
