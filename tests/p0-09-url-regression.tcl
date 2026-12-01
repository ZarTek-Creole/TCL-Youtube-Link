# Régression extraction URL YouTube moderne.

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

set videoId dQw4w9WgXcQ

test url-watch-1.0 {URL watch avec paramètres} -body {
    ::YouTubeLink::extractVideoId "https://www.youtube.com/watch?feature=share&v=$videoId"
} -result dQw4w9WgXcQ

test url-short-1.0 {URL courte} -body {
    ::YouTubeLink::extractVideoId "https://youtu.be/$videoId?t=10"
} -result dQw4w9WgXcQ

test url-shorts-1.0 {URL Shorts} -body {
    ::YouTubeLink::extractVideoId "https://youtube.com/shorts/$videoId"
} -result dQw4w9WgXcQ

test url-embed-1.0 {URL embed et no-cookie} -body {
    list [::YouTubeLink::extractVideoId "https://www.youtube.com/embed/$videoId"] [::YouTubeLink::extractVideoId "https://youtube-nocookie.com/embed/$videoId"]
} -result {dQw4w9WgXcQ dQw4w9WgXcQ}

test url-reject-domain-1.0 {Domaine voisin rejeté} -body {
    ::YouTubeLink::extractVideoId "https://notyoutube.com/watch?v=$videoId"
} -result {}

test url-reject-length-1.0 {ID de longueur invalide rejeté} -body {
    ::YouTubeLink::extractVideoId "https://youtu.be/short-id"
} -result {}

cleanupTests
