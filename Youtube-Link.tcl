###############################################################################################
#
#    Name        :
#        TCL-Youtube-Link.tcl
#
#    Description    :
#        This script retrieves information about Youtube titles using Youtube API V3.
#        Allows you to search for titles with keywords
#        It listens to youtube links on trade shows and displays title information
#
#        Ce script récupère des informations sur les titres Youtube à l'aide de l'API Youtube V3.
#        Permet de rechercher des titres avec des mots clefs
#        Il écoute les liens youtube sur les salons et affiche les informations des titres
#
#    Donation    :
#        github.com/ZarTek-Creole/DONATE
#
#    Auteur        :
#        ZarTek @ github.com/ZarTek-Creole
#
#    Website        :
#        github.com/ZarTek-Creole/TCL-Youtube-Link
#
#    Support        :
#        github.com/ZarTek-Creole/TCL-Youtube-Link/issues
#
#    Docs        :
#        github.com/ZarTek-Creole/TCL-Youtube-Link/wiki
#
#    Thanks to    :
#        m00nie                 base code                                       www.m00nie.com
#        Imhotep                ask and details                                 from www.eggdrop.fr
#        CrazyCat               community french and help of eggdrop            https://www.eggdrop.fr
#        MenzAgitat             tips/toolbox                                    https://boulets.eggdrop.fr
#
###############################################################################################

# Décharger si déjà charger : Reset du script
if { [::tcl::info::commands ::YouTubeLink::Script:Unload] eq "::YouTubeLink::Script:Unload" } { ::YouTubeLink::Script:Unload }

namespace eval ::YouTubeLink {
    variable API
    variable YTDB
    variable CMDIRC
    variable Annonce
    variable Throttled
    variable Script
    variable Bind
    variable Channels
    variable SearchState
    variable ScriptDir [file dirname [file normalize [info script]]]

    # Valeur du scripts :
    array set Script {
        "Name"                  "TCL-YouTube-Link"
        "Auteur"                "ZarTek-Creole @ https://github.com/ZarTek-Creole"
        "Version"               "2.7.2"
        "Debug"                 "0"
    }

    ######################################################################################
    ### Configuration runtime — valeurs sûres, surchargeables par Youtube-Link.conf
    ######################################################################################
    # La clé API n'est jamais stockée dans le code. Elle doit être fournie par
    # Youtube-Link.conf, fichier local ignoré par Git.
    set API(Key)                ""
    set API(Timeout)            10
    set API(Max_Resultats)      5
    set CMDIRC(Public)          "!yt !youtube"
    set CMDIRC(Public_Flags)    "-"
    set Annonce(Prefix)         "\002\00301,00You\00300,04Tube\003\002"
    set Annonce(Message)        "\002\00307\${MUSIC_TITLE}\002 \00305(\00314Durée:\00307 \${MUSIC_DURATION}\00305)-(\00314Nombre de vues: \00307\${MUSIC_VIEWED}\00305)-(\00314Chaine:\00307 \${MUSIC_CHANNEL}\00305)-(\00314Publiée:\00307 \${MUSIC_PUBLISH}\00305)\003"
    set Annonce(Message_Search) "\002\00305\${ITEM_NUM}\00314)\003 \00307\${ITEM_TITLE} \002\00314-\003 \00305\${ITEM_LINK}\003"
    set Annonce(Null_Resultat)  "\002\00305Aucun Resultat trouvé.\003"
    set Annonce(Split_Char)     " \00304|\003 "
    set Annonce(Max_Links)      2
    set Annonce(Max_Bytes)      400
    set Format(Date)            "%d/%m/%Y"
    set Format(Date_locale)     "fr"
    set Channels(Allow)         "*"
    set Throttled(User)         5
    set Throttled(Channel)      5
    set Throttled(Link)         5

    ###############################################################################
    ### Configuration avancée non utilisateur
    ###############################################################################
    set API(URL)                "https://www.googleapis.com/youtube/v3"
    set API(UserAgent)          "Mozilla/5.0 (compatible; TCL-Youtube-Link/3)"
    set Bind(RE_URLMatching)    {(?:http(?:s|).{3}|)(?:www.|)(?:youtube.com\/watch\?.*v=|youtu.be\/)([\w-]{11})}
    set Bind(Matching)          {*youtu*be*/*}
    set Annonce(URL_YT)         "https://youtu.be/"
    ### Fin de la Configuration avancées
    ###############################################################################
}

###############################################################################
### Procédure principale
###############################################################################
setudef flag youtube
# Afficher les séparateurs de milliers dans un nombre
proc ::YouTubeLink::add_thousand_separators { Nombre {seprator " "} } {
    # https://boulets.eggdrop.fr/tcl/routines/tcl-toolbox-0001.html
    return [::tcl::string::trimleft [::tcl::string::reverse [regsub -all {...} [::tcl::string::reverse ${Nombre}] {&.}]] "${seprator}"]
}
proc ::YouTubeLink::stripControlChars {text} {
    regsub -all {[\x00-\x1f\x7f-\x9f]} ${text} {}
}
proc ::YouTubeLink::DEBUG { text } {
    variable Script
    if { ${::YouTubeLink::Script(Debug)} } { ::YouTubeLink::LOG "\[${::YouTubeLink::Script(Name)}\] ${text}" }
}
proc ::YouTubeLink::LOG { text } {
    putlog [::YouTubeLink::stripControlChars ${text}]
}
proc ::YouTubeLink::LOGLEVEL { level channel text } {
    putloglev ${level} ${channel} [::YouTubeLink::stripControlChars ${text}]
}
# Formate une date ISO 8601 de l'API YouTube sans laisser une erreur Tcl
# interrompre une annonce IRC. Une date inconnue ou invalide devient N/A.
proc ::YouTubeLink::formatPublishDate { iso8601 } {
    if { ${iso8601} eq "" } {
        return "N/A"
    }

    if { [catch {
        ::clock::iso8601 parse_time ${iso8601}
    } timestamp] } {
        ::YouTubeLink::DEBUG "::YouTubeLink::formatPublishDate unable to parse ${iso8601}"
        return "N/A"
    }

    if { ![catch {
        clock format ${timestamp} -format ${::YouTubeLink::Format(Date)} -locale ${::YouTubeLink::Format(Date_locale)}
    } formattedDate] } {
        return ${formattedDate}
    }

    ::YouTubeLink::DEBUG "::YouTubeLink::formatPublishDate locale ${::YouTubeLink::Format(Date_locale)} unavailable; using default locale"
    if { [catch {
        clock format ${timestamp} -format ${::YouTubeLink::Format(Date)}
    } formattedDate] } {
        ::YouTubeLink::DEBUG "::YouTubeLink::formatPublishDate unable to format ${iso8601}"
        return "N/A"
    }

    return ${formattedDate}
}
namespace eval ::YouTubeLink::video {}
namespace eval ::YouTubeLink::SearchState {
    variable values
    variable expires
    variable ttl 300
    variable maxItems 50
    array set values {}
    array set expires {}
}
proc ::YouTubeLink::SearchState::key {chan nick} {
    return "${chan}\u001f${nick}"
}
proc ::YouTubeLink::SearchState::clear {} {
    variable values
    variable expires
    array unset values
    array unset expires
}
proc ::YouTubeLink::SearchState::store {chan nick ids} {
    variable values
    variable expires
    variable ttl
    variable maxItems
    set key [::YouTubeLink::SearchState::key ${chan} ${nick}]
    set values(${key}) [lrange ${ids} 0 [expr {$maxItems - 1}]]
    set expires(${key}) [expr {[clock seconds] + ${ttl}}]
}
proc ::YouTubeLink::SearchState::get {chan nick number} {
    variable values
    variable expires
    set key [::YouTubeLink::SearchState::key ${chan} ${nick}]
    if {![info exists values(${key})] || ![string is integer -strict ${number}] || ${number} < 1} { return "" }
    if {[info exists expires(${key})] && [clock seconds] >= $expires(${key})} {
        unset -nocomplain values(${key}) expires(${key})
        return ""
    }
    return [lindex $values(${key}) [expr {$number - 1}]]
}
proc ::YouTubeLink::SearchState::expire {chan nick} {
    variable values
    variable expires
    set key [::YouTubeLink::SearchState::key ${chan} ${nick}]
    unset -nocomplain values(${key}) expires(${key})
}
proc ::YouTubeLink::LoadConfig { } {
    variable Script
    variable Config
    variable API
    variable CMDIRC
    variable Annonce
    variable Format
    variable Channels
    variable Throttled
    variable ScriptDir

    set configPath [file join ${ScriptDir} Youtube-Link.conf]
    if {![file readable $configPath]} {
        putlog "${Script(Name)} configuration absente: ${configPath}; chargement annule"
        return 0
    }
    catch {unset Config}
    array set Config {}
    if {[catch {uplevel #0 [list source $configPath]} errorMessage]} {
        putlog "${Script(Name)} configuration invalide: ${errorMessage}"
        return 0
    }
    foreach arrayName {API CMDIRC Annonce Format Channels Throttled} {
        if {[array exists ::YouTubeLink::Config]} {
            foreach key [array names Config "${arrayName}(*)"] {
                set target [string range $key [expr {[string length $arrayName] + 1}] end-1]
                set ::YouTubeLink::${arrayName}($target) $Config($key)
            }
        }
    }
    if {$API(Key) eq "" || $API(Key) eq "<YOUR_API_KEY>"} {
        putlog "${Script(Name)} configuration refusee: API(Key) doit etre une vraie cle"
        return 0
    }
    foreach {name arrayName key min max} {
        API(Timeout) API Timeout 1 120
        API(Max_Resultats) API Max_Resultats 1 50
        Annonce(Max_Links) Annonce Max_Links 1 10
        Annonce(Max_Bytes) Annonce Max_Bytes 100 400
        Throttled(User) Throttled User 0 86400
        Throttled(Channel) Throttled Channel 0 86400
        Throttled(Link) Throttled Link 0 86400
    } {
        set value [set ::YouTubeLink::${arrayName}(${key})]
        if {![string is integer -strict $value] || $value < $min || $value > $max} {
            putlog "${Script(Name)} configuration refusee: ${name} hors limites"
            return 0
        }
    }
    foreach template {Message Message_Search Null_Resultat Split_Char Prefix} {
        if {![info exists Annonce($template)] || [string first "\n" $Annonce($template)] >= 0 || [string first "\r" $Annonce($template)] >= 0} {
            putlog "${Script(Name)} configuration refusee: template Annonce(${template}) invalide"
            return 0
        }
    }
    return 1
}

proc ::YouTubeLink::renderTemplate {template values maxBytes} {
    set rendered ${template}
    foreach token {MUSIC_TITLE MUSIC_CHANNEL MUSIC_DURATION MUSIC_PUBLISH MUSIC_VIEWED ITEM_NUM ITEM_TITLE ITEM_LINK} {
        set value ""
        if {[dict exists ${values} ${token}]} { set value [dict get ${values} ${token}] }
        set value [::YouTubeLink::stripControlChars ${value}]
        set rendered [string map [list "\${${token}}" ${value}] ${rendered}]
    }
    while {[string bytelength ${rendered}] > ${maxBytes} && [string length ${rendered}] > 0} {
        set rendered [string range ${rendered} 0 end-1]
    }
    return ${rendered}
}

# Construit un payload IRC borné, préfixe compris. La coupe se fait sur des
# caractères Tcl complets afin de ne jamais produire un fragment UTF-8 invalide.
proc ::YouTubeLink::boundedIrcPayload {prefix body maxBytes} {
    regsub -all {[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]} ${prefix} {} prefix
    regsub -all {[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]} ${body} {} body
    set payload "${prefix} ${body}"
    while {[string bytelength ${payload}] > ${maxBytes} && [string length ${body}] > 0} {
        set body [string range ${body} 0 end-1]
        set payload "${prefix} ${body}"
    }
    if {[string bytelength ${payload}] > ${maxBytes}} {
        set payload ${prefix}
        while {[string bytelength ${payload}] > ${maxBytes} && [string length ${payload}] > 0} {
            set payload [string range ${payload} 0 end-1]
        }
    }
    return ${payload}
}

proc ::YouTubeLink::sendMessage {chan body} {
    set payload [::YouTubeLink::boundedIrcPayload ${::YouTubeLink::Annonce(Prefix)} ${body} ${::YouTubeLink::Annonce(Max_Bytes)}]
    puthelp "PRIVMSG ${chan} :${payload}"
}

proc ::YouTubeLink::video::value {item path default} {
    if {[catch {dict get $item {*}$path} value] || $value eq ""} { return $default }
    return $value
}

proc ::YouTubeLink::video::fromApiItem {item} {
    set snippet [::YouTubeLink::video::value $item {snippet} {}]
    set statistics [::YouTubeLink::video::value $item {statistics} {}]
    set contentDetails [::YouTubeLink::video::value $item {contentDetails} {}]
    set state "vod"
    if {[dict exists $snippet liveBroadcastContent]} { set state [dict get $snippet liveBroadcastContent] }
    if {$state ni {live upcoming}} { set state "vod" }
    return [dict create \
        id [::YouTubeLink::video::value $item {id} ""] \
        title [encoding convertfrom [::YouTubeLink::video::value $snippet {title} "N/A"]] \
        channel [encoding convertfrom [::YouTubeLink::video::value $snippet {channelTitle} "N/A"]] \
        published [::YouTubeLink::video::value $snippet {publishedAt} ""] \
        duration [::YouTubeLink::video::value $contentDetails {duration} ""] \
        views [::YouTubeLink::video::value $statistics {viewCount} "0"] \
        thumbnail [::YouTubeLink::video::value [::YouTubeLink::video::value $snippet {thumbnails} {}] {high url} [::YouTubeLink::video::value [::YouTubeLink::video::value $snippet {thumbnails} {}] {medium url} ""]] \
        state $state]
}

proc ::YouTubeLink::INIT { } {
    variable Script
    variable API
    variable CMDIRC
    variable Bind

    #############################################################################
    ### Initialisation
    #############################################################################

    if {![::YouTubeLink::LoadConfig]} { return }

    if { [package vcompare [regexp -inline {^[[:digit:]\.]+} ${::version}] 1.6.20] == -1 } { ::YouTubeLink::LOGLEVEL o * "\[${::YouTubeLink::Script(Name)} - erreur\] La version de votre Eggdrop est ${::version}\003; ${::YouTubeLink::Script(Name)} ne fonctionnera correctement que sur les Eggdrops version 1.6.20 ou supérieure." ; return }
    if { [::tcl::info::tclversion] < 8.5 } { ::YouTubeLink::LOGLEVEL o * "\[${::YouTubeLink::Script(Name)} - erreur\] ${::YouTubeLink::Script(Name)} nécessite que Tcl 8.5 (ou plus) soit installé pour fonctionner. Votre version actuelle de Tcl est ${::tcl_version}\003." ; return }
    if { [catch { package require tls 1.7.11 }] } { ::YouTubeLink::LOGLEVEL o * "\[${::YouTubeLink::Script(Name)} - erreur\] ${::YouTubeLink::Script(Name)} nécessite le package tls 1.7 (ou plus) pour fonctionner. Le chargement du script a été annulé." ; return }
    if { [catch { package require http 2.8.9 }] } { ::YouTubeLink::LOGLEVEL o * "\[${::YouTubeLink::Script(Name)} - erreur\] ${::YouTubeLink::Script(Name)} nécessite le package http 2.8.9 (ou plus) pour fonctionner. Le chargement du script a été annulé." ; return }
    if { [catch { package require json 1.3 }] } { ::YouTubeLink::LOGLEVEL o * "\[${::YouTubeLink::Script(Name)} - erreur\] ${::YouTubeLink::Script(Name)} nécessite le package json 1.3 (ou plus) pour fonctionner. Le chargement du script a été annulé." ; return }
    if { [catch { package require clock::iso8601 0.1 }] } { ::YouTubeLink::LOGLEVEL o * "\[${::YouTubeLink::Script(Name)} - erreur\] ${::YouTubeLink::Script(Name)} nécessite que le package clock::iso8601 0.1 soit installé. Le chargement du script a été annulé." ; return }

    ::http::config -useragent ${::YouTubeLink::API(UserAgent)}
    ###############################################################################
    ### Binds
    ###############################################################################
    foreach b ${::YouTubeLink::CMDIRC(Public)} { bind pub ${::YouTubeLink::CMDIRC(Public_Flags)} ${b} ::YouTubeLink::IRC:Search }
    bind pubm ${::YouTubeLink::CMDIRC(Public_Flags)} "% ${::YouTubeLink::Bind(Matching)}" ::YouTubeLink::IRC:Listen:Links
    bind evnt - prerehash ::YouTubeLink::Script:Unload

    putlog "${::YouTubeLink::Script(Name)} ${::YouTubeLink::Script(Version)} by ${::YouTubeLink::Script(Auteur)} loaded."
}
proc ::YouTubeLink::Script:Unload {args} {
    variable Script
    putlog "Désallocation des ressources de ${::YouTubeLink::Script(Name)} ..."
    set namespaceName [namespace current]
    foreach binding [binds *${namespaceName}*] {
        set bindType [lindex ${binding} 0]
        set bindFlags [lindex ${binding} 1]
        set bindMatch [lindex ${binding} 2]
        set bindCommand [lindex ${binding} 3]
        if {$bindCommand eq ""} { set bindCommand [lindex ${binding} 4] }
        if {$bindType ne "" && $bindCommand ne ""} {
            catch {unbind ${bindType} ${bindFlags} ${bindMatch} ${bindCommand}}
            putlog "unbind ${bindType} ${bindFlags} ${bindMatch} ${bindCommand}"
        }
    }
    foreach running_utimer [utimers] {
        if { [::tcl::string::match "*[namespace current]::*" [lindex ${running_utimer} 1]] } { killutimer [lindex ${running_utimer} 2] }
    }
    namespace delete [namespace current] ::[namespace current]
}
proc ::YouTubeLink::ThrottleKey { type value } {
    return "${type}:${value}"
}
proc ::YouTubeLink::ThrottleCheck { nick chan link } {
    set linkKey [::YouTubeLink::ThrottleKey link ${link}]
    set channelKey [::YouTubeLink::ThrottleKey channel ${chan}]
    set userKey [::YouTubeLink::ThrottleKey user ${nick}]
    if { [info exists ::YouTubeLink::Throttled(${linkKey})]} {
        ::YouTubeLink::DEBUG "::YouTubeLink::ThrottleCheck search term or video id: ${link}, is Throttled at the moment"
        return 1
    } elseif {[info exists ::YouTubeLink::Throttled(${channelKey})]} {
        ::YouTubeLink::DEBUG  "::YouTubeLink::ThrottleCheck Channel ${chan} is Throttled at the moment"
        return 1
    } elseif {[info exists ::YouTubeLink::Throttled(${userKey})]} {
        ::YouTubeLink::DEBUG  "::YouTubeLink::ThrottleCheck User ${nick} is Throttled at the moment"
        return 1
    } else {
        set ::YouTubeLink::Throttled(${userKey}) [utimer ${::YouTubeLink::Throttled(User)} [list unset ::YouTubeLink::Throttled(${userKey})]]
        set ::YouTubeLink::Throttled(${channelKey}) [utimer ${::YouTubeLink::Throttled(Channel)} [list unset ::YouTubeLink::Throttled(${channelKey})]]
        set ::YouTubeLink::Throttled(${linkKey}) [utimer ${::YouTubeLink::Throttled(Link)} [list unset ::YouTubeLink::Throttled(${linkKey})]]
        return 0
    }
}
proc ::YouTubeLink::extractVideoId { text } {
    set pattern {(?i)(?:^|[[:space:]<(])https?://(?:www\.)?(?:youtube\.com/(?:watch\?[^[:space:]]*?v=|shorts/|embed/)|youtube-nocookie\.com/embed/|youtu\.be/)([[:alnum:]_-]{11})(?:[^[:alnum:]_-]|$)}
    if {[regexp -- ${pattern} ${text} -> id]} { return ${id} }
    return ""
}
proc ::YouTubeLink::API:ControlInfo { URL_DATA } {
    if { [dict exists ${URL_DATA} error] } {
        set errorData [dict get ${URL_DATA} error]
        if {[dict exists ${errorData} message] && [dict get ${errorData} message] ne ""} {
            return -code error [dict get ${errorData} message]
        }
        return -code error "erreur API YouTube inconnue"
    }
    return ${URL_DATA}
}
proc ::YouTubeLink::API:GetInfo { URL_Link } {
    # Le client retourne toujours un dictionnaire valide ou une erreur Tcl
    # normalisée. Les appelants peuvent donc utiliser catch sans manipuler
    # une réponse vide ou un token HTTP encore actif.
    array set httpconfig [::http::config]
    set token ""
    set registered 0
    set result {}
    set operationStatus [catch {
        # Ne pas forcer TLS 1.0 : tls négocie la version moderne disponible.
        ::http::register https 443 [list ::tls::socket]
        set registered 1
        ::http::config -urlencoding utf-8 -useragent ${::YouTubeLink::API(UserAgent)}
        if { [catch {
            set token [::http::geturl ${URL_Link} -timeout [expr {${::YouTubeLink::API(Timeout)} * 1000}]]
        } transportError] } {
            return -code error "connexion HTTP impossible"
        }

        set protocolStatus [::http::status ${token}]
        set responseCode [::http::ncode ${token}]
        if { ${protocolStatus} ne "ok" || ${responseCode} < 200 || ${responseCode} >= 300 } {
            return -code error "statut HTTP ${responseCode}"
        }

        set receivedData [::http::data ${token}]
        if { ${receivedData} eq "" } {
            return -code error "réponse HTTP vide"
        }
        if { [catch { set result [json::json2dict ${receivedData}] } ] } {
            return -code error "réponse JSON invalide"
        }
        if { [catch { dict exists ${result} items } hasItems] || !${hasItems} } {
            return -code error "réponse API invalide"
        }
    } operationError]

    # cleanup doit être tenté dès qu'un token a été créé, y compris après
    # timeout, statut HTTP inattendu ou erreur de désérialisation.
    if { ${token} ne "" } {
        catch { ::http::cleanup ${token} }
    }
    if { ${registered} } {
        catch { ::http::unregister https }
    }
    catch {
        ::http::config -urlencoding ${httpconfig(-urlencoding)} \
            -useragent ${httpconfig(-useragent)}
    }

    if { ${operationStatus} } {
        ::YouTubeLink::DEBUG "::YouTubeLink::API:GetInfo request failed: ${operationError}"
        return -code error "${operationError}"
    }
    return ${result}
}
proc ::YouTubeLink::IRC:Search { nick uhost hand chan text } {
    if {
        ${::YouTubeLink::Channels(Allow)} != "*" &&                             \
            [lsearch -nocase ${::YouTubeLink::Channels(Allow)} ${chan}] == "-1" &&    \
            ![channel get ${chan} youtube]
    } {
        return
    }
    set subcommand [string tolower [lindex ${text} 0]]
    if {$subcommand eq "help" && [lindex ${text} 1] eq ""} {
        ::YouTubeLink::sendMessage ${chan} "Commandes: !yt <recherche>, !yt info <num>, !yt help, !yt version"
        return
    }
    if {$subcommand eq "version" && [lindex ${text} 1] eq ""} {
        ::YouTubeLink::sendMessage ${chan} "${::YouTubeLink::Script(Name)} ${::YouTubeLink::Script(Version)}"
        return
    }
    # !yt info 1
    if {
        [string match -nocase "info" [lindex ${text} 0]]                        \
            && [string is digit -strict [lindex ${text} 1]]                     \
            && [lindex ${text} 2] == ""                                         \
            && [::YouTubeLink::SearchState::get ${chan} ${nick} [lindex ${text} 1]] ne ""
    } {
        set NUM    [lindex ${text} 1]
        ::YouTubeLink::IRC:Listen:Links ${nick} ${uhost} ${hand} ${chan} "${::YouTubeLink::Annonce(URL_YT)}[::YouTubeLink::SearchState::get ${chan} ${nick} ${NUM}]"
        return
    }

    if { [::YouTubeLink::ThrottleCheck ${nick} ${chan} ${text}] } {
        ::YouTubeLink::DEBUG  "::YouTubeLink::IRC:Search INFO: ThrottleCheck protection: ${nick} ${chan} ${text}"
        return
    }
    ::YouTubeLink::DEBUG "::YouTubeLink::IRC:Search is running with ${text} from ${chan}/${nick}"

    set URL_Link                "${::YouTubeLink::API(URL)}/search?part=snippet&fields=items(id(videoId),snippet(title))&[::http::formatQuery key ${::YouTubeLink::API(Key)} maxResults ${::YouTubeLink::API(Max_Resultats)} type video q [lrange [split ${text}] 0 end]]"
    if { [ catch {
        set URL_DATA [::YouTubeLink::API:GetInfo ${URL_Link}]
        ::YouTubeLink::API:ControlInfo ${URL_DATA}
    } ERROR_MSG ] } {
        ::YouTubeLink::sendMessage ${chan} "ERROR: ${ERROR_MSG}"
        return
    }
    set ITEMS_DATA              [dict get ${URL_DATA} items]
    set ITEMS_DATA_LENGTH       [llength ${ITEMS_DATA}]
    set ITEM_NUM                0
    set LOOP_NUM                0
    set SEARCH_IDS              {}
    set output                  ""
    set MUSIC_DURATION          "N/A"
    set MUSIC_PUBLISH            "N/A"
    set MUSIC_CHANNEL            "N/A"
    set MUSIC_VIEWED             "0"
    if { ${ITEMS_DATA_LENGTH} == 0 } {
        ::YouTubeLink::sendMessage ${chan} ${Annonce(Null_Resultat)}
        return
    }
    set needDetails [expr {
        [string match "*MUSIC_DURATION*" ${::YouTubeLink::Annonce(Message_Search)}] ||
        [string match "*MUSIC_PUBLISH*" ${::YouTubeLink::Annonce(Message_Search)}] ||
        [string match "*MUSIC_CHANNEL*" ${::YouTubeLink::Annonce(Message_Search)}] ||
        [string match "*MUSIC_VIEWED*" ${::YouTubeLink::Annonce(Message_Search)}]
    }]
    set detailsById {}
    if {${needDetails}} {
        set detailIds {}
        foreach searchItem ${ITEMS_DATA} {
            set detailId [::YouTubeLink::video::value ${searchItem} {id videoId} ""]
            if {$detailId ne ""} { lappend detailIds ${detailId} }
        }
        if {[llength ${detailIds}] > 0} {
            set URL_Link "${::YouTubeLink::API(URL)}/videos?[::http::formatQuery id [join ${detailIds} ,] part snippet,statistics,contentDetails fields {items(id,snippet(title,channelTitle,publishedAt),statistics(viewCount),contentDetails(duration))} key ${::YouTubeLink::API(Key)}]"
            if {[catch {
                set DETAIL_DATA [::YouTubeLink::API:GetInfo ${URL_Link}]
                ::YouTubeLink::API:ControlInfo ${DETAIL_DATA}
            } ERROR_MSG]} {
                ::YouTubeLink::sendMessage ${chan} "ERROR: ${ERROR_MSG}"
                return
            }
            foreach detailItem [dict get ${DETAIL_DATA} items] {
                set detailModel [::YouTubeLink::video::fromApiItem ${detailItem}]
                set detailId [dict get ${detailModel} id]
                if {$detailId ne ""} { dict set detailsById ${detailId} ${detailModel} }
            }
        }
    }
    for { set i 0 } { ${i} < ${ITEMS_DATA_LENGTH} } { incr i } {
        set SEARCH_ITEM        [lindex ${ITEMS_DATA} ${i}]
        set ITEM_ID            [::YouTubeLink::video::value ${SEARCH_ITEM} {id videoId} ""]
        if { ${ITEM_ID} == "" } { continue }

        incr ITEM_NUM
        incr LOOP_NUM
        lappend SEARCH_IDS ${ITEM_ID}
        set ::YouTubeLink::YTDB($ITEM_NUM)    ${ITEM_ID}
        set TMP_TITLE           [::YouTubeLink::video::value ${SEARCH_ITEM} {snippet title} "N/A"]
        set ITEM_TITLE          [string map -nocase [list "&amp;" "&" "&#39;" "'" "&quot;" "\""] ${TMP_TITLE}];
        set ITEM_LINK           "${::YouTubeLink::Annonce(URL_YT)}${ITEM_ID}";

        if {${needDetails} && [dict exists ${detailsById} ${ITEM_ID}]} {
            set VIDEO           [dict get ${detailsById} ${ITEM_ID}]
            set MUSIC_PUBLISH   [::YouTubeLink::formatPublishDate [dict get ${VIDEO} published]]
            set MUSIC_CHANNEL   [dict get ${VIDEO} channel]
            set MUSIC_DURATION  [::YouTubeLink::format::duration [dict get ${VIDEO} duration]]
            set MUSIC_VIEWED    [::YouTubeLink::add_thousand_separators [dict get ${VIDEO} views] .]
        }

        set bodyBudget [expr {${::YouTubeLink::Annonce(Max_Bytes)} - [string bytelength "${::YouTubeLink::Annonce(Prefix)} "]}]
        set renderedItem [::YouTubeLink::renderTemplate ${::YouTubeLink::Annonce(Message_Search)} [dict create ITEM_NUM ${ITEM_NUM} ITEM_TITLE ${ITEM_TITLE} ITEM_LINK ${ITEM_LINK} MUSIC_DURATION ${MUSIC_DURATION} MUSIC_PUBLISH ${MUSIC_PUBLISH} MUSIC_CHANNEL ${MUSIC_CHANNEL} MUSIC_VIEWED ${MUSIC_VIEWED}] ${bodyBudget}]
        set candidate "${output}${renderedItem}${::YouTubeLink::Annonce(Split_Char)}"
        if {${output} ne "" && [string bytelength ${candidate}] > ${bodyBudget}} {
            ::YouTubeLink::sendMessage ${chan} [string trimright ${output} ${::YouTubeLink::Annonce(Split_Char)}]
            set output ""
            set LOOP_NUM 0
        }
        append output ${renderedItem} ${::YouTubeLink::Annonce(Split_Char)}
        if { ${LOOP_NUM} == ${Annonce(Max_Links)} } {
            set LOOP_NUM        0
            ::YouTubeLink::sendMessage ${chan} [string trimright ${output} ${::YouTubeLink::Annonce(Split_Char)}]
            set output          ""
        }
    }
    if { ${output} != "" } {
        ::YouTubeLink::sendMessage ${chan} [string trimright ${output} ${::YouTubeLink::Annonce(Split_Char)}]
    }
    ::YouTubeLink::SearchState::store ${chan} ${nick} ${SEARCH_IDS}
    set CMD     [lindex ${::YouTubeLink::CMDIRC(Public)} 0]
    ::YouTubeLink::sendMessage ${chan} "Info: ${CMD} info <num>"
}

proc ::YouTubeLink::IRC:Listen:Links {nick uhost hand chan text} {
    if {
        ${::YouTubeLink::Channels(Allow)} != "*" &&                             \
            [lsearch -nocase ${::YouTubeLink::Channels(Allow)} ${chan}] == "-1" &&    \
            ![channel get ${chan} youtube]
    } {
        return
    }
    ::YouTubeLink::DEBUG "::YouTubeLink::IRC:Listen:Links is running with ${text} from ${chan}/${nick}"

    set id [::YouTubeLink::extractVideoId ${text}]
    if { ${id} eq "" } {
        ::YouTubeLink::DEBUG "::YouTubeLink::IRC:Listen:Links ERREUR: regexp ${::YouTubeLink::Bind(RE_URLMatching)} not match ${text} sur ${chan}"
        return
    }
    set URL_Link "${::YouTubeLink::Annonce(URL_YT)}${id}"
    if { [::YouTubeLink::ThrottleCheck ${nick} ${chan} ${id}] } {
        ::YouTubeLink::DEBUG  "::YouTubeLink::IRC:Listen:Links INFO: ThrottleCheck protection: ${nick} ${chan} ${text}"
        return
    }
    ::YouTubeLink::DEBUG "::YouTubeLink::IRC:Listen:Links info: url is: ${URL_Link} and id is: ${id}"
    set URL_Link                "${::YouTubeLink::API(URL)}/videos?id=${id}&part=snippet,statistics,contentDetails&fields=items(snippet(title,channelTitle,publishedAt),statistics(viewCount),contentDetails(duration))&[::http::formatQuery key ${::YouTubeLink::API(Key)}]"
    if { [ catch {
        set URL_DATA [::YouTubeLink::API:GetInfo ${URL_Link}]
        ::YouTubeLink::API:ControlInfo ${URL_DATA}
    } ERROR_MSG ] } {
        ::YouTubeLink::sendMessage ${chan} "ERROR: ${ERROR_MSG}"
        return
    }
    set ITEMS_DATA              [lindex [dict get ${URL_DATA} items] 0]
    if {$ITEMS_DATA eq ""} {
        ::YouTubeLink::sendMessage ${chan} ${::YouTubeLink::Annonce(Null_Resultat)}
        return
    }
    set VIDEO                   [::YouTubeLink::video::fromApiItem $ITEMS_DATA]
    set MUSIC_TITLE             [dict get $VIDEO title]
    set MUSIC_PUBLISH           [::YouTubeLink::formatPublishDate [dict get $VIDEO published]]
    set MUSIC_CHANNEL           [dict get $VIDEO channel]
    set MUSIC_DURATION          [::YouTubeLink::format::duration [dict get $VIDEO duration]]
    set MUSIC_VIEWED            [::YouTubeLink::add_thousand_separators [dict get $VIDEO views] .]
    ::YouTubeLink::sendMessage ${chan} [::YouTubeLink::renderTemplate ${::YouTubeLink::Annonce(Message)} [dict create MUSIC_TITLE ${MUSIC_TITLE} MUSIC_CHANNEL ${MUSIC_CHANNEL} MUSIC_DURATION ${MUSIC_DURATION} MUSIC_PUBLISH ${MUSIC_PUBLISH} MUSIC_VIEWED ${MUSIC_VIEWED}] ${::YouTubeLink::Annonce(Max_Bytes)}]
}

# Formate les durées VOD renvoyées par l'API YouTube (ISO 8601).
# Les durées YouTube sont des durées entières de la forme PT[nH][nM][nS].
namespace eval ::YouTubeLink::format {}
# Une durée nulle reste une durée valide : l'état live doit être fourni par
# les champs API dédiés et ne doit pas être déduit de PT0S.
proc ::YouTubeLink::format::duration { isoDuration } {
    if { ![regexp {^PT(?:([0-9]+)H)?(?:([0-9]+)M)?(?:([0-9]+)S)?$} ${isoDuration} -> hours minutes seconds] } {
        return "N/A"
    }
    if { ${hours} eq "" && ${minutes} eq "" && ${seconds} eq "" } {
        return "N/A"
    }

    if { ${hours} eq "" } { set hours 0 }
    if { ${minutes} eq "" } { set minutes 0 }
    if { ${seconds} eq "" } { set seconds 0 }

    if { ${hours} > 0 } {
        return [format "%02d:%02d:%02d" ${hours} ${minutes} ${seconds}]
    }
    return [format "%02d:%02d" ${minutes} ${seconds}]
}

# Compatibilité avec les configurations et extensions qui appellent encore
# l'ancien nom de procédure. Les nouveaux appels doivent utiliser format::duration.
proc ::YouTubeLink::FCT:ISO8601:TO:DURATION { isoDuration } {
    return [::YouTubeLink::format::duration ${isoDuration}]
}
# Chargement du script
::YouTubeLink::INIT
