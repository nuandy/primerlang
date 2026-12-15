# Changes a platform as a file of hooks says, with these lines before `@functions`, each followed by one
# line of Primer:
#
#     @after TEXT        the line is put after the first line of the platform that has TEXT in it
#     @before TEXT       the line is put before it
#     @replace TEXT      the line is what TEXT becomes, wherever it is
#
# With `-linux` or `-macos` after the word (`@replace-linux TEXT`), only on that system: on the other one
# it is left out, and its TEXT need not be there.
#
# A line that is put in has the room in front of it of the line it is put beside. A TEXT that is not in
# the platform stops it, so that a case cannot go on without its hook when the platform has changed.
#
#     awk -v platform=linux -f insert.awk HOOKS PLATFORM
FNR == NR {
    if ($0 == "@functions") { done_plan = 1 }
    if (done_plan) { next }
    if (skipping) { skipping = 0; next }
    if (waiting) { code[count] = $0; waiting = 0; next }
    word = $1
    only = ""
    if (word ~ /-(linux|macos)$/) { only = substr(word, index(word, "-") + 1); word = substr(word, 1, index(word, "-") - 1) }
    if (word == "@after" || word == "@before" || word == "@replace") {
        if (only != "" && only != platform) { skipping = 1; next }
        count++
        kind[count] = substr(word, 2)
        anchor[count] = substr($0, length($1) + 2)
        waiting = 1
    }
    next
}
{
    line = $0
    match(line, /^[ \t]*/)
    room = substr(line, 1, RLENGTH)
    after_text = ""
    for (i = 1; i <= count; i++) {
        if (index(line, anchor[i]) == 0) { continue }
        if (kind[i] == "replace") {
            changed = ""
            while ((at = index(line, anchor[i])) > 0) {
                changed = changed substr(line, 1, at - 1) code[i]
                line = substr(line, at + length(anchor[i]))
            }
            line = changed line
            found[i] = 1
        } else if (!found[i]) {
            found[i] = 1
            if (kind[i] == "before") { print room code[i] } else { after_text = after_text room code[i] "\n" }
        }
    }
    print line
    printf "%s", after_text
}
END {
    for (i = 1; i <= count; i++) {
        if (!found[i]) {
            print "tests/hooks: the platform has no line with `" anchor[i] "` in it, for `@" kind[i] "`." > "/dev/stderr"
            failed = 1
        }
    }
    if (failed) { exit 1 }
}
