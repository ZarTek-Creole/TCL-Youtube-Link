# Régression renderer : remplacement de tokens sans subst ni dépassement IRC.

package require tcltest 2
namespace import ::tcltest::*
set ::version 1.9.5
proc setudef args {}
proc bind args {}
proc binds args { return {} }
proc utimers {} { return {} }
proc utimer args { return 1 }
proc killutimer args {}
proc channel args { return 1 }
proc putlog args {}
proc putloglev args {}
proc puthelp args {}
namespace eval ::tls { proc socket args { error tls } }
package provide tls 1.8.0
namespace eval ::http { proc config args { return {-urlencoding utf-8 -useragent test} } }
package provide http 2.9.0
package provide json 1.3
namespace eval ::clock::iso8601 { proc parse_time value { return 0 }; namespace export parse_time; namespace ensemble create -command ::clock::iso8601 }
package provide clock::iso8601 0.1
source [file normalize [file join [file dirname [info script]] .. Youtube-Link.tcl]]

test renderer-no-eval-1.0 {Une valeur ne peut pas exécuter de substitution Tcl} -body {
    ::YouTubeLink::renderTemplate {Titre: ${MUSIC_TITLE}} [dict create MUSIC_TITLE {[$::does_not_exist]}] 100
} -result {Titre: [$::does_not_exist]}

test renderer-sanitizes-values-1.0 {Les contrôles sont supprimés des valeurs YouTube} -body {
    ::YouTubeLink::renderTemplate {${MUSIC_TITLE}} [dict create MUSIC_TITLE "A\u0003B\r\nC"] 100
} -result {ABC}

test renderer-bounded-1.0 {La sortie est bornée en octets} -body {
    set result [::YouTubeLink::renderTemplate {${MUSIC_TITLE}} [dict create MUSIC_TITLE [string repeat x 20]] 10]
    string bytelength $result
} -result 10

test renderer-preserves-unicode-1.0 {Le renderer conserve les caractères Unicode} -body {
    ::YouTubeLink::renderTemplate {${MUSIC_TITLE}} [dict create MUSIC_TITLE {é 日本 🎵}] 100
} -result {é 日本 🎵}

cleanupTests
