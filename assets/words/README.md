# Word list and definitions

`enable1.txt` is the ENABLE word list (Enhanced North American Benchmark
Lexicon), 172,823 English words, one per line in lower case. Its authors
placed it in the public domain, so it can be shipped in a paid or
ad-supported app with no licence fee or credit required.

Copy used: https://github.com/dolph/dictionary (`enable1.txt`).

The game loads words of 2 to 15 letters, then applies two hand-made lists:

- `extra.txt` adds modern words that ENABLE lacks (314 words).
- `blocked.txt` removes offensive words (257 words). Matching is exact, so
  list every form. Mild or double-meaning words such as `cock` are still
  allowed.

That leaves 168,608 words. To change either list, edit the file and restart the
game.

## Definitions

`definitions.txt` holds the short meanings shown on the results screen. It is
generated from Princeton WordNet 3.0 plus the hand-written entries in
`tool/definitions_extra.txt`; don't edit it directly. About 60% of the
playable words have one, and more of the short, common ones. To add or fix
one, edit `definitions_extra.txt` and run `tool/build_definitions.py` (its
first lines say how). Rerun it after changing `extra.txt` or `blocked.txt`.

WordNet is free for commercial use as long as `WORDNET_LICENSE.txt` ships with
the app, so keep that file in `pubspec.yaml`.
