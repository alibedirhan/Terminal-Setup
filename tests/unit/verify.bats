#!/usr/bin/env bats
# Başlangıç fotoğrafıyla karşılaştırma

load '../helpers/common'

setup() {
    setup_fakesys
    load_lib
}

@test "fotoğraf listeleri bayt sırasıyla yazılır" {
    printf 'bash\ncoreutils\nlibfoo2\nlibfoo-dev\nLibUpper\n' > "$FAKE_ROOT/dpkg.txt"
    mkdir -p "$HOME/.config" "$HOME/Android"
    baseline_take
    LC_ALL=C sort -c "$TS_BASELINE_DIR/packages.txt"
    LC_ALL=C sort -c "$TS_BASELINE_DIR/paths.txt"
}

# Eski sürümler listeleri dil sırasıyla yazıyordu; Ubuntu 26.04'ün uutils
# comm'u bayt sırası beklediği için yanlış fark ve uyarı çıkıyordu.
@test "farklı sırayla yazılmış eski fotoğraf yanlış fark göstermez" {
    printf 'bash\ncoreutils\nlibfoo2\nlibfoo-dev\n' > "$FAKE_ROOT/dpkg.txt"
    mkdir -p "$HOME/.config" "$HOME/Android"
    git config --global user.name tester
    git config --global core.editor vi
    baseline_take
    local f
    for f in packages paths gitconfig; do
        sort -r "$TS_BASELINE_DIR/$f.txt" > "$TS_TMP/r"
        cp "$TS_TMP/r" "$TS_BASELINE_DIR/$f.txt"
    done
    run verify_against_baseline
    [ "$status" -eq 0 ]
    [[ "$output" != *"sorted"* ]]
    [[ "$output" != *"olmayan"* ]]
    [[ "$output" != *"Fotoğraftan sonra"* ]]
    [[ "$output" != *"farklı"* ]]
}

@test "fotoğraftan sonra eklenen paket ve dosya bilgi olarak gösterilir" {
    baseline_take
    echo libyeni-dev >> "$FAKE_ROOT/dpkg.txt"
    mkdir -p "$HOME/.yeni"
    run verify_against_baseline
    [ "$status" -eq 0 ]
    [[ "$output" == *"libyeni-dev"* ]]
    [[ "$output" == *".yeni"* ]]
}
