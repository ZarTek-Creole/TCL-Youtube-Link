# Régression P0-01 : formatage défensif de date et annonce de lien.
# Ce test ne contacte ni Eggdrop ni l'API YouTube réelle.

package require tcltest 2
namespace import ::tcltest::*

namespace eval ::testSupport {
    variable messages {}
}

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
proc puthelp {message args} {
    lappend ::testSupport::messages $message
}

namespace eval ::tls {
    proc socket {args} {
        error "La connexion TLS n'est pas disponible dans le harnais de test"
    }
}
package provide tls 1.8.0

namespace eval ::http {
    variable configuration
    array set configuration {
        -urlencoding utf-8
        -useragent {}
    }

    proc config {args} {
        variable configuration
        if {[llength $args] == 0} {
            return [array get configuration]
        }
        foreach {option value} $args {
            set configuration($option) $value
        }
        return {}
    }

    proc formatQuery {args} {
        return [join $args &]
    }
}
package provide http 2.9.0

namespace eval ::json {
    proc json2dict {value} {
        return $value
    }
}
package provide json 1.3

namespace eval ::clock::iso8601 {
    proc parse_time {value} {
        if {$value eq "2024-01-02T03:04:05Z"} {
            return 1704164645
        }
        error "Horodatage ISO 8601 invalide : $value"
    }
    namespace export parse_time
    namespace ensemble create -command ::clock::iso8601
}
package provide clock::iso8601 0.1

set scriptPath [file normalize [file join [file dirname [info script]] .. Youtube-Link.tcl]]
source $scriptPath

proc ::testSupport::videoResponse {{publishedAt {2024-01-02T03:04:05Z}}} {
    set snippet [dict create \
        title {Demo title} \
        channelTitle {Demo channel}]
    if {$publishedAt ne ""} {
        dict set snippet publishedAt $publishedAt
    }

    return [dict create items [list [dict create \
        snippet $snippet \
        statistics [dict create viewCount 12345] \
        contentDetails [dict create duration PT3M5S]]]]
}

set ::testSupport::apiResponse [::testSupport::videoResponse]
rename ::YouTubeLink::API:GetInfo ::YouTubeLink::API:GetInfo:network
proc ::YouTubeLink::API:GetInfo {url} {
    return $::testSupport::apiResponse
}

test p0-01-format-publish-date-valid-1.0 {
    Une date ISO 8601 valide est rendue selon le format configure.
} -body {
    ::YouTubeLink::formatPublishDate "2024-01-02T03:04:05Z"
} -result "02/01/2024"

test p0-01-format-publish-date-fallback-1.0 {
    Une date absente ou invalide ne propage pas d'exception Tcl.
} -body {
    list \
        [::YouTubeLink::formatPublishDate {}] \
        [::YouTubeLink::formatPublishDate {invalid-date}]
} -result {N/A N/A}

test p0-01-link-announcement-date-1.0 {
    L'annonce d'un lien valide est envoyee et contient la date formatee.
} -setup {
    set ::testSupport::messages {}
    set ::testSupport::apiResponse [::testSupport::videoResponse]
    array unset ::YouTubeLink::Throttled user:Nick
    array unset ::YouTubeLink::Throttled channel:#channel
    array unset ::YouTubeLink::Throttled link:dQw4w9WgXcQ
} -body {
    if {[catch {
        ::YouTubeLink::IRC:Listen:Links Nick ident@host handle #channel \
            https://youtu.be/dQw4w9WgXcQ
    } errorMessage]} {
        error $errorMessage
    }
    set message [lindex $::testSupport::messages 0]
    list 0 [llength $::testSupport::messages] [string match {*02/01/2024*} $message]
} -result {0 1 1}

test p0-01-link-announcement-date-missing-1.0 {
    L'absence de date dans une video n'interrompt pas l'annonce du lien.
} -setup {
    set ::testSupport::messages {}
    set ::testSupport::apiResponse [::testSupport::videoResponse {}]
    array unset ::YouTubeLink::Throttled user:Nick
    array unset ::YouTubeLink::Throttled channel:#channel
    array unset ::YouTubeLink::Throttled link:dQw4w9WgXcQ
} -body {
    if {[catch {
        ::YouTubeLink::IRC:Listen:Links Nick ident@host handle #channel \
            https://youtu.be/dQw4w9WgXcQ
    } errorMessage]} {
        error $errorMessage
    }
    set message [lindex $::testSupport::messages 0]
    list 0 [llength $::testSupport::messages] [string match {*N/A*} $message]
} -result {0 1 1}

cleanupTests
