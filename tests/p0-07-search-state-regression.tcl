# Régression P0-06 : état de recherche isolé par canal et utilisateur.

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

test search-state-isolated-1.0 {Deux contextes ne partagent pas leurs IDs} -body {
    ::YouTubeLink::SearchState::clear
    ::YouTubeLink::SearchState::store #one Alice {id-one id-two}
    ::YouTubeLink::SearchState::store #two Bob {id-three}
    list [::YouTubeLink::SearchState::get #one Alice 1] [::YouTubeLink::SearchState::get #two Bob 1] [::YouTubeLink::SearchState::get #two Bob 2]
} -result {id-one id-three {}}

test search-state-replace-1.0 {Une nouvelle recherche remplace l’ancienne liste du contexte} -body {
    ::YouTubeLink::SearchState::store #one Alice {new-id}
    list [::YouTubeLink::SearchState::get #one Alice 1] [::YouTubeLink::SearchState::get #one Alice 2]
} -result {new-id {}}

test search-state-expire-1.0 {Un contexte expiré ne retourne plus de résultat} -body {
    ::YouTubeLink::SearchState::store #one Alice {expiring-id}
    ::YouTubeLink::SearchState::expire #one Alice
    ::YouTubeLink::SearchState::get #one Alice 1
} -result {}

test throttle-typed-keys-1.0 {Les catégories de throttle ne collisionnent pas} -body {
    array unset ::YouTubeLink::Throttled
    list [::YouTubeLink::ThrottleKey user same] [::YouTubeLink::ThrottleKey channel same] [::YouTubeLink::ThrottleKey link same]
} -result {user:same channel:same link:same}

cleanupTests
