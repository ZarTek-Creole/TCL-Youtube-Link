# Régression aide IRC : help/version ne contactent pas l'API.

package require tcltest 2
namespace import ::tcltest::*
set ::version 1.9.5
namespace eval ::testSupport { variable messages {} }
proc setudef args {}
proc bind args {}
proc binds args { return {} }
proc utimers {} { return {} }
proc utimer args { return 1 }
proc killutimer args {}
proc channel args { return 1 }
proc putlog args {}
proc putloglev args {}
proc puthelp message { lappend ::testSupport::messages $message }
namespace eval ::tls { proc socket args { error tls } }
package provide tls 1.8.0
namespace eval ::http { proc config args { return {-urlencoding utf-8 -useragent test} } }
package provide http 2.9.0
package provide json 1.3
namespace eval ::clock::iso8601 { proc parse_time value { return 0 }; namespace export parse_time; namespace ensemble create -command ::clock::iso8601 }
package provide clock::iso8601 0.1
source [file normalize [file join [file dirname [info script]] .. Youtube-Link.tcl]]

foreach {name text needle} {
    help "help" "Commandes"
    version "version" "TCL-YouTube-Link 2.7.2"
} {
    test "irc-${name}-1.0" "La commande ${name} répond localement" -setup {
        set ::testSupport::messages {}
    } -body {
        ::YouTubeLink::IRC:Search Nick ident hand #channel $text
        list [llength $::testSupport::messages] [string match "*${needle}*" [join $::testSupport::messages]]
    } -result {1 1}
}

cleanupTests
