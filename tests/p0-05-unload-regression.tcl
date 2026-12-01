# Régression unload : les bindings doivent être réellement supprimés.

package require tcltest 2
namespace import ::tcltest::*

set ::version 1.9.5
namespace eval ::testSupport { variable unbound {} }
proc setudef args {}
proc bind args {}
proc binds args { return {{pub - !yt ::YouTubeLink::IRC:Search x} {pubm - {% *youtu*be*/*} ::YouTubeLink::IRC:Listen:Links x} {evnt - prerehash ::YouTubeLink::Script:Unload x}} }
proc unbind args { lappend ::testSupport::unbound $args }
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

test unload-unbinds-1.0 {L'unload exécute unbind pour chaque binding du namespace} -body {
    set ::testSupport::unbound {}
    ::YouTubeLink::Script:Unload
    llength $::testSupport::unbound
} -result 3

cleanupTests
