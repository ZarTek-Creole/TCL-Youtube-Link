# Régression P0-02 : formatage des durées ISO 8601 YouTube.
# Ce test ne contacte ni Eggdrop ni l'API YouTube réelle.

package require tcltest 2
namespace import ::tcltest::*

set ::version 1.9.5
proc setudef {args} {}
proc bind {args} {}
proc binds {args} { return {} }
proc utimers {} { return {} }
proc utimer {seconds command} { return 1 }
proc killutimer {args} {}
proc channel {subcommand channel flag} { return 1 }
proc putlog {args} {}
proc putloglev {args} {}
proc puthelp {args} {}

namespace eval ::tls {
    proc socket {args} { error "TLS indisponible dans le test" }
}
package provide tls 1.8.0

namespace eval ::http {
    variable configuration
    array set configuration {-urlencoding utf-8 -useragent {}}
    proc config {args} {
        variable configuration
        if {[llength $args] == 0} { return [array get configuration] }
        foreach {option value} $args { set configuration($option) $value }
        return {}
    }
    proc formatQuery {args} { return [join $args &] }
}
package provide http 2.9.0

namespace eval ::json {
    proc json2dict {value} { return $value }
}
package provide json 1.3

namespace eval ::clock::iso8601 {
    proc parse_time {value} { return 0 }
    namespace export parse_time
    namespace ensemble create -command ::clock::iso8601
}
package provide clock::iso8601 0.1

source [file normalize [file join [file dirname [info script]] .. Youtube-Link.tcl]]

test p0-02-duration-minutes-seconds-1.0 {
    Une durée VOD courte est rendue MM:SS avec zéro-padding.
} -body {
    ::YouTubeLink::format::duration PT3M5S
} -result {03:05}

test p0-02-duration-hours-only-1.0 {
    Une durée en heures est rendue HH:MM:SS.
} -body {
    ::YouTubeLink::format::duration PT1H
} -result {01:00:00}

test p0-02-duration-minutes-only-1.0 {
    Une minute seule est rendue MM:SS.
} -body {
    ::YouTubeLink::format::duration PT1M
} -result {01:00}

test p0-02-duration-full-1.0 {
    Une durée avec heures, minutes et secondes est rendue sans perte.
} -body {
    ::YouTubeLink::format::duration PT1H2M3S
} -result {01:02:03}

test p0-02-duration-zero-1.0 {
    PT0S représente une durée nulle et non un flux implicite.
} -body {
    ::YouTubeLink::format::duration PT0S
} -result {00:00}

test p0-02-duration-seconds-only-1.0 {
    Les secondes seules sont rendues MM:SS.
} -body {
    ::YouTubeLink::format::duration PT5S
} -result {00:05}

test p0-02-duration-legacy-wrapper-1.0 {
    L'ancien nom de procédure reste compatible avec les extensions.
} -body {
    ::YouTubeLink::FCT:ISO8601:TO:DURATION PT1M
} -result {01:00}

test p0-02-duration-invalid-1.0 {
    Une valeur non ISO 8601 retourne N/A sans exception.
} -body {
    list \
        [::YouTubeLink::format::duration {}] \
        [::YouTubeLink::format::duration PT] \
        [::YouTubeLink::format::duration 1H2M]
} -result {N/A N/A N/A}

cleanupTests
