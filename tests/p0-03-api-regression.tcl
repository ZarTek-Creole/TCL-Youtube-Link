# Régression P0-03 : client HTTP/API normalisé et nettoyage garanti.
# Aucun réseau réel et aucune clé API réelle ne sont utilisés.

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

namespace eval ::testSupport {
    variable httpMode success
    variable cleanedTokens {}
    variable unregisterCount 0
    variable registerCommand {}
}

namespace eval ::tls {
    proc socket {args} { error "TLS indisponible dans le test" }
}
package provide tls 1.8.0

namespace eval ::http {
    variable configuration
    array set configuration {
        -urlencoding iso8859-1
        -useragent original-agent
    }

    proc config {args} {
        variable configuration
        if {[llength $args] == 0} { return [array get configuration] }
        foreach {option value} $args { set configuration($option) $value }
        return {}
    }

    proc register {scheme port command} { set ::testSupport::registerCommand $command; return {} }
    proc unregister {scheme} { incr ::testSupport::unregisterCount }
    proc geturl {url args} {
        if {$::testSupport::httpMode eq "transport"} {
            error "connection refused"
        }
        return token-1
    }
    proc status {token} {
        if {$::testSupport::httpMode eq "http"} { return error }
        return ok
    }
    proc ncode {token} {
        if {$::testSupport::httpMode eq "http"} { return 503 }
        return 200
    }
    proc data {token} {
        if {$::testSupport::httpMode eq "empty"} { return "" }
        return {{"items":[{"id":"ok"}]}}
    }
    proc cleanup {token} {
        lappend ::testSupport::cleanedTokens $token
    }
    proc formatQuery {args} { return [join $args &] }
}
package provide http 2.9.0

namespace eval ::json {
    proc json2dict {value} {
        if {$::testSupport::httpMode eq "json"} { error "invalid JSON" }
        if {$::testSupport::httpMode eq "schema"} { return [dict create unexpected value] }
        return [dict create items [list [dict create id ok]]]
    }
}
package provide json 1.3

namespace eval ::clock::iso8601 {
    proc parse_time {value} { return 0 }
    namespace export parse_time
    namespace ensemble create -command ::clock::iso8601
}
package provide clock::iso8601 0.1

source [file normalize [file join [file dirname [info script]] .. Youtube-Link.tcl]]

proc ::testSupport::reset {} {
    set ::testSupport::cleanedTokens {}
    set ::testSupport::unregisterCount 0
    set ::testSupport::registerCommand {}
    set ::testSupport::httpMode success
    ::http::config -urlencoding iso8859-1 -useragent original-agent
}

test p0-03-api-success-1.0 {
    Un appel API valide retourne les données et nettoie le token.
} -setup {
    ::testSupport::reset
} -body {
    set result [::YouTubeLink::API:GetInfo https://example.invalid/api]
    array set restored [::http::config]
    list [dict get [lindex [dict get $result items] 0] id] \
        $::testSupport::cleanedTokens $::testSupport::unregisterCount \
        $restored(-urlencoding) $restored(-useragent)
} -result {ok token-1 1 iso8859-1 original-agent}

test p0-03-api-modern-tls-default-1.0 {
    Le callback HTTPS ne force pas TLS 1.0 et laisse la négociation moderne au package tls.
} -setup {
    ::testSupport::reset
} -body {
    ::YouTubeLink::API:GetInfo https://example.invalid/api
    set ::testSupport::registerCommand
} -result {::tls::socket}

test p0-03-api-transport-error-cleanup-1.0 {
    Une erreur de transport est normalisée et ne laisse pas de token.
} -setup {
    ::testSupport::reset
    set ::testSupport::httpMode transport
} -body {
    set status [catch {::YouTubeLink::API:GetInfo https://example.invalid/api} message]
    array set restored [::http::config]
    list $status [string match {*connexion HTTP impossible*} $message] \
        $::testSupport::cleanedTokens $::testSupport::unregisterCount \
        $restored(-urlencoding) $restored(-useragent)
} -result {1 1 {} 1 iso8859-1 original-agent}

test p0-03-api-http-error-cleanup-1.0 {
    Un statut HTTP non OK est normalisé et nettoie le token.
} -setup {
    ::testSupport::reset
    set ::testSupport::httpMode http
} -body {
    set status [catch {::YouTubeLink::API:GetInfo https://example.invalid/api} message]
    list $status [string match {*statut HTTP 503*} $message] \
        $::testSupport::cleanedTokens $::testSupport::unregisterCount
} -result {1 1 token-1 1}

test p0-03-api-json-error-cleanup-1.0 {
    Un JSON invalide est normalisé et nettoie le token.
} -setup {
    ::testSupport::reset
    set ::testSupport::httpMode json
} -body {
    set status [catch {::YouTubeLink::API:GetInfo https://example.invalid/api} message]
    list $status [string match {*réponse JSON invalide*} $message] \
        $::testSupport::cleanedTokens $::testSupport::unregisterCount
} -result {1 1 token-1 1}

test p0-03-api-empty-response-1.0 {
    Une réponse HTTP vide est normalisée et nettoie le token.
} -setup {
    ::testSupport::reset
    set ::testSupport::httpMode empty
} -body {
    set status [catch {::YouTubeLink::API:GetInfo https://example.invalid/api} message]
    list $status [string match {*réponse HTTP vide*} $message] \
        $::testSupport::cleanedTokens $::testSupport::unregisterCount
} -result {1 1 token-1 1}

test p0-03-api-schema-error-cleanup-1.0 {
    Un JSON valide mais sans items est refusé et nettoie le token.
} -setup {
    ::testSupport::reset
    set ::testSupport::httpMode schema
} -body {
    set status [catch {::YouTubeLink::API:GetInfo https://example.invalid/api} message]
    list $status [string match {*réponse API invalide*} $message] \
        $::testSupport::cleanedTokens $::testSupport::unregisterCount
} -result {1 1 token-1 1}

test p0-03-api-error-without-message-1.0 {
    Une erreur API sans message exploitable reste normalisée.
} -body {
    set status [catch {::YouTubeLink::API:ControlInfo [dict create error [dict create]]} message]
    list $status $message
} -result {1 {erreur API YouTube inconnue}}

cleanupTests
