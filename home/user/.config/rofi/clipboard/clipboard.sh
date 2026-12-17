#!/bin/bash

# ██████╗ ███████╗███╗   ██╗██╗  ██╗
# ██╔══██╗██╔════╝████╗  ██║╚██╗██╔╝
# ██████╔╝█████╗  ██╔██╗ ██║ ╚███╔╝
# ██╔══██╗██╔══╝  ██║╚██╗██║ ██╔██╗
# ██████╔╝███████╗██║ ╚████║██╔╝ ██╗
# ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
CLEAR_ID="CLEAR_ALL_DATA"
CLEAR_TEXT="Clear Clipboard History"

selected=$({
    # 1. Process the normal clipvault history first
    clipvault list | while read -r line; do
        id=$(echo "$line" | cut -f 1)
        content=$(echo "$line" | cut -f 2-)
        
        display_content="$content"
        
        if [[ "$content" == *"[[ binary data"* ]] || [[ "$content" == *"[[ image"* ]]; then
            icon="image-x-generic"
            display_content="Imagen Copiada"
        elif [[ "$content" == http* ]]; then
            icon="emblem-web"
        elif [[ "$content" == file://* ]] || [[ "$content" == /* ]] || [[ "$content" == ~/* ]]; then
            
            # multiple files
            if [[ "$content" == *" file://"* ]] || [[ "$content" == *" /"* ]]; then
                icon="system-file-manager"
                
                first_file="${content%% file://*}"
                first_file="${first_file%% /*}"
                first_file="${first_file#file://}"
                
                first_file_decoded="${first_file//%20/ }"
                display_content="$(basename "$first_file_decoded") + varios archivos"
            else
                clean_path="${content#file://}"
                
                decoded_path="${clean_path//%20/ }"
                display_content="$(basename "$decoded_path")"
                
                test_path="${decoded_path/#\~/$HOME}"
                
                if [ -d "$test_path" ]; then
                    icon="folder"
                else
                    content_lower="${decoded_path,,}"
                    if [[ "$content_lower" == *.pdf* ]]; then icon="x-office-document"
                    elif [[ "$content_lower" == *.txt* ]]; then icon="text-x-generic"
                    elif [[ "$content_lower" =~ \.(jpg|jpeg|png|gif|webp|svg) ]]; then icon="image-x-generic"
                    elif [[ "$content_lower" =~ \.(mp4|mkv|avi|mov|webm) ]]; then icon="video-x-generic"
                    elif [[ "$content_lower" =~ \.(mp3|wav|flac|ogg) ]]; then icon="audio-x-generic"
                    elif [[ "$content_lower" =~ \.(zip|tar|gz|rar|7z) ]]; then icon="package-x-generic"
                    elif [[ "$content_lower" =~ \.(js|ts|tsx|jsx|json|css|rasi) ]]; then icon="text-x-script" 
                    else icon="application-x-generic"
                    fi
                fi
            fi
        else
            icon="edit-copy"
        fi
        
        printf "%s\t%s\0icon\x1f%s\n" "$id" "$display_content" "$icon"
    done
    
    # 2. Inject the Clear Option at the very bottom
    echo -e "${CLEAR_ID}\t${CLEAR_TEXT}\0icon\x1f${SCRIPT_DIR}/clear.png"
    
} | rofi -dmenu -no-sort -display-columns 2 -theme "${SCRIPT_DIR}/style.rasi")

# 3. Process what you selected
if [[ -n "$selected" ]]; then
    if [[ "$selected" == *"$CLEAR_ID"* ]]; then
        clipvault clear 
        notify-send "Clipboard" "History cleared successfully!"
    else
        item_id=$(echo "$selected" | cut -f 1)
        
        original_line=$(clipvault list | awk -v id="$item_id" '$1 == id {print $0}')
        original_content=$(echo "$original_line" | cut -f 2-)
        
        if [[ "$original_content" == *"[[ binary data"* ]] || [[ "$original_content" == *"[[ image"* ]]; then
            pre_copy_first=$(clipvault list | awk 'NR==1 {print $1}')
            echo "$item_id" | clipvault get | wl-copy --type image/png
            sleep 0.1
            post_copy_first=$(clipvault list | awk 'NR==1 {print $1}')
            if [[ "$post_copy_first" != "$pre_copy_first" && "$post_copy_first" != "$item_id" ]]; then
                clipvault delete "$item_id"
            fi
            
        elif [[ "$original_content" == *file://* ]] || [[ "$original_content" == /* ]] || [[ "$original_content" == ~/* ]]; then
            
            raw_text=$(echo "$item_id" | clipvault get)
            
            expanded_text="${raw_text// file:\/\//$'\n'file://}"
            expanded_text="${expanded_text// \//$'\n'/}"
            
            valid_uris=""
            all_files_exist=false
            
            while IFS= read -r uri; do
                uri="${uri#"${uri%%[![:space:]]*}"}"
                uri="${uri%"${uri##*[![:space:]]}"}"
                [[ -z "$uri" ]] && continue
                
                clean_uri="${uri#file://}"
                clean_uri="${clean_uri/#\~/$HOME}"
                safe_uri="${clean_uri//\\/\\\\}"
                decoded_path=$(printf '%b' "${safe_uri//%/\\x}")
                
                if [[ -e "$decoded_path" ]]; then
                    if [[ "$uri" == /* ]]; then
                        encoded_uri="${uri// /%20}"
                        valid_uris+="file://${encoded_uri}\r\n"
                    else
                        valid_uris+="${uri}\r\n"
                    fi
                    all_files_exist=true
                fi
            done <<< "$expanded_text"
            
            if [[ "$all_files_exist" == true && -n "$valid_uris" ]]; then
            	pre_copy_first=$(clipvault list | awk 'NR==1 {print $1}')
                echo -ne "$valid_uris" | wl-copy --type text/uri-list
                sleep 0.1
                post_copy_first=$(clipvault list | awk 'NR==1 {print $1}')
                if [[ "$post_copy_first" != "$pre_copy_first" && "$post_copy_first" != "$item_id" ]]; then
                    clipvault delete "$item_id"                    
                fi 
            else
                echo "$item_id" | clipvault get | wl-copy 
            fi
        else
            echo "$item_id" | clipvault get | wl-copy
        fi

        sleep 0.1
        ydotool key 29:1 47:1 47:0 29:0  # Ctrl+V
    fi
fi
