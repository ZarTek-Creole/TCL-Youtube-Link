# Régression : la limite IRC porte sur le payload complet, préfixe compris.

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
set ::testPuthelp {}
proc puthelp message { lappend ::testPuthelp $message }
namespace eval ::tls { proc socket args { error tls } }
package provide tls 1.8.0
namespace eval ::http { proc config args { return {-urlencoding utf-8 -useragent test} } }
package provide http 2.9.0
package provide json 1.3
namespace eval ::clock::iso8601 { proc parse_time value { return 0 }; namespace export parse_time; namespace ensemble create -command ::clock::iso8601 }
package provide clock::iso8601 0.1
source [file normalize [file join [file dirname [info script]] .. Youtube-Link.tcl]]

set ::YouTubeLink::Annonce(Prefix) {YT}
set ::YouTubeLink::Annonce(Max_Bytes) 12

test irc-message-bounded-1.0 {Le préfixe est inclus dans la limite en octets} -body {
    set payload [::YouTubeLink::boundedIrcPayload YT [string repeat x 100] 12]
    string bytelength $payload
} -result 12

test irc-message-preserves-prefix-1.0 {Le bornage conserve le préfixe et le séparateur IRC} -body {
    ::YouTubeLink::boundedIrcPayload YT [string repeat x 100] 12
} -result {YT xxxxxxxxx}

test irc-message-utf8-safe-1.0 {Le bornage ne coupe pas un caractère UTF-8} -body {
    ::YouTubeLink::boundedIrcPayload YT ééééé 9
} -result {YT ééé}

test irc-message-sends-irc-command-1.0 {L’envoi conserve le format PRIVMSG} -body {
    ::YouTubeLink::sendMessage #chan hello
    lindex $::testPuthelp end
} -result {PRIVMSG #chan :YT hello}

cleanupTests
