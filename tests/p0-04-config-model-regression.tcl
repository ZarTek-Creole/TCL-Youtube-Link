# Régressions configuration externe et modèle vidéo défensif.
# Aucun réseau et aucune clé réelle ne sont utilisés.

package require tcltest 2
namespace import ::tcltest::*

set ::version 1.9.5
proc setudef {args} {}
proc bind {args} { lappend ::testSupport::bindings $args }
proc binds {args} { return {} }
proc utimers {} { return {} }
proc utimer {args} { return 1 }
proc killutimer {args} {}
proc channel {args} { return 1 }
proc putlog {args} { lappend ::testSupport::logs $args }
proc putloglev {args} { lappend ::testSupport::logs $args }
proc puthelp {args} {}

namespace eval ::testSupport {
    variable bindings {}
    variable logs {}
    variable root {}
}
namespace eval ::tls { proc socket {args} { error tls } }
package provide tls 1.8.0
namespace eval ::http {
    proc config {args} { return {-urlencoding utf-8 -useragent test} }
}
package provide http 2.9.0
package provide json 1.3
namespace eval ::clock::iso8601 {
    proc parse_time {value} { return 0 }
    namespace export parse_time
    namespace ensemble create -command ::clock::iso8601
}
package provide clock::iso8601 0.1

set root [file normalize [file join [file dirname [info script]] ..]]
set ::testSupport::root $root
source [file join $root Youtube-Link.tcl]
set configPath [file join $root Youtube-Link.conf]

proc ::testSupport::writeConfig {key} {
    set channel [open [file join $::testSupport::root Youtube-Link.conf] w]
    puts $channel [format {array set ::YouTubeLink::Config {API(Key) %s}} $key]
    close $channel
}
proc ::testSupport::removeConfig {} {
    file delete -force [file join $::testSupport::root Youtube-Link.conf]
}

# Le fichier absent est refusé et n'installe aucun bind.
test config-missing-1.0 {Une configuration absente est refusée} -setup {
    ::testSupport::removeConfig
    set ::testSupport::logs {}
} -body {
    list [::YouTubeLink::LoadConfig] [llength $::testSupport::bindings] [string match {*configuration absente*} [join $::testSupport::logs]]
} -result {0 0 1}

test config-placeholder-1.0 {Le placeholder est refusé sans exposer de valeur} -setup {
    ::testSupport::writeConfig {<YOUR_API_KEY>}
    set ::testSupport::logs {}
} -body {
    list [::YouTubeLink::LoadConfig] [string match {*configuration refusee*} [join $::testSupport::logs]] [string match {*YOUR_API_KEY*} [join $::testSupport::logs]]
} -result {0 1 0}

test config-valid-1.0 {Une configuration factice valide est chargée} -setup {
    ::testSupport::writeConfig {fake-key-for-test}
} -body {
    list [::YouTubeLink::LoadConfig] $::YouTubeLink::API(Key)
} -result {1 fake-key-for-test}

test model-incomplete-1.0 {Un item incomplet fournit tous les champs sûrs} -body {
    set model [::YouTubeLink::video::fromApiItem [dict create id abc snippet [dict create title Demo]]]
    list [dict get $model id] [dict get $model title] [dict get $model channel] [dict get $model duration] [dict get $model views] [dict get $model state]
} -result {abc Demo N/A {} 0 vod}

test model-live-state-1.0 {L'état live est conservé dans le modèle} -body {
    set model [::YouTubeLink::video::fromApiItem [dict create snippet [dict create liveBroadcastContent live]]]
    dict get $model state
} -result live

::testSupport::removeConfig
cleanupTests
