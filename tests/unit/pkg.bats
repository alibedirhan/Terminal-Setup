#!/usr/bin/env bats
# Paket eylemleri: fark tabanlı kayıt ve güvenli kaldırma

load '../helpers/common'

setup() {
    setup_fakesys
    load_lib
    TS_CURRENT_COMPONENT=bat
}

@test "act_pkg istenen paketi ve bağımlılığını kaydeder" {
    act_pkg bat
    pkg_is_installed bat
    pkg_is_installed libgit2
    ledger_has pkg bat
    ledger_has pkg libgit2
}

@test "dil sırası bayt sırasından farklı olsa da önceden kurulu paket kaydedilmez" {
    # en_US sırasında libgit2 < libgit-dev, bayt sırasında tersi. comm bayt
    # sırası bekler; liste dil sırasıyla yazılırsa önceden kurulu libgit-dev
    # deftere girer ve kaldırmada silinirdi (Ubuntu 26.04, uutils coreutils).
    local loc
    for loc in en_US.UTF-8 C.UTF-8; do
        PATH=/usr/bin:/bin locale -a 2>/dev/null | grep -qix "${loc/UTF-8/utf8}" && break
    done
    export LC_ALL="$loc"
    printf 'bash\ncoreutils\nlibgit-dev\n' > "$FAKE_ROOT/dpkg.txt"
    act_pkg bat
    [ "$(ledger_lines bat | awk -F'\t' '$2 == "pkg" { print $3 }' | LC_ALL=C sort | tr '\n' ' ')" = "bat libgit2 " ]
}

@test "önceden kurulu paket kaydedilmez ve apt çağrılmaz" {
    echo bat >> "$FAKE_ROOT/dpkg.txt"
    act_pkg bat
    ! ledger_has pkg bat || false
    [ ! -f "$FAKE_ROOT/apt.log" ]
}

@test "apt hatası başarısız döner" {
    touch "$FAKE_ROOT/apt-fail"
    run act_pkg bat
    [ "$status" -ne 0 ]
}

@test "pkg_purge_owned yalnızca verilen paketleri siler" {
    echo vim >> "$FAKE_ROOT/dpkg.txt"
    act_pkg bat
    pkg_purge_owned bat libgit2
    ! pkg_is_installed bat || false
    ! pkg_is_installed libgit2 || false
    pkg_is_installed vim
}

@test "başka bir pakete gerekli bağımlılık silinmez" {
    act_pkg bat
    # Kullanıcı sonradan libgit2'ye bağlı bir paket kuruyor
    echo "userapp: libgit2" >> "$FAKE_ROOT/deps"
    echo userapp >> "$FAKE_ROOT/dpkg.txt"
    pkg_purge_owned bat libgit2
    ! pkg_is_installed bat || false
    pkg_is_installed libgit2
    pkg_is_installed userapp
    [ "${PKG_SKIPPED[*]}" = "libgit2" ]
}

@test "prova modunda apt çağrılmaz" {
    TS_DRY_RUN=1
    run act_pkg bat
    [ "$status" -eq 0 ]
    [[ "$output" == *"[plan] apt-get install bat"* ]]
    [ ! -f "$FAKE_ROOT/apt.log" ]
}
