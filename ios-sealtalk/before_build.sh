#!/bin/sh

echo "------sealtalk build start ----------------"
SEALTALK_FRAMEWORKER_PATH="./framework"
if [ ! -d "$SEALTALK_FRAMEWORKER_PATH" ]; then
    mkdir -p "$SEALTALK_FRAMEWORKER_PATH"
fi
echo "----- Need_Extract_Arch = ${Need_Extract_Arch} -----"

function is_simulator_build(){
    case "${PLATFORM_NAME:-}${EFFECTIVE_PLATFORM_NAME:-}${SDK_NAME:-}" in
        *iphonesimulator*) return 0 ;;
        *) return 1 ;;
    esac
}

function current_sdk_dir(){
    if is_simulator_build; then
        echo "iphonesimulator.sdk"
    else
        echo "iphoneos.sdk"
    fi
}

function copy_frameworks_from_dir(){
    Source_Dir=$1
    Dest_Dir=$2
    if [ ! -d "$Source_Dir" ]; then
        echo "error: framework directory not found: $Source_Dir" >&2
        exit 1
    fi

    Has_Framework="false"
    for Framework_Path in "$Source_Dir"/*.framework; do
        [ -e "$Framework_Path" ] || continue
        Has_Framework="true"
        cp -af "$Framework_Path" "$Dest_Dir"
    done

    if [ "$Has_Framework" != "true" ]; then
        echo "error: no framework found in: $Source_Dir" >&2
        exit 1
    fi
}

function strip_arch_if_present(){
    Binary_Path=$1
    Arch_Name=$2
    if lipo -verify_arch "$Arch_Name" "$Binary_Path" >/dev/null 2>&1; then
        lipo -remove "$Arch_Name" "$Binary_Path" -output "$Binary_Path"
    fi
}

function copy_sdk(){
    SDK_Path=$1
    SealTalk_Path=$2
    SDK_Name=$3
    echo "----- SealTalk_Path: ${SealTalk_Path} -----"
    echo "----- SDK_Path: ${SDK_Path} -----"
    cp -af ${SDK_Path}/bin/* $SealTalk_Path
    copy_frameworks_from_dir "${SDK_Path}/bin_tmp/$(current_sdk_dir)" "$SealTalk_Path"
    rm -rf ${SealTalk_Path}/*.xcframework
    if [ "${Need_Extract_Arch}" = "true" ] && ! is_simulator_build; then
        strip_arch_if_present "${SealTalk_Path}/${SDK_Name}.framework/${SDK_Name}" "x86_64"
        strip_arch_if_present "${SealTalk_Path}/${SDK_Name}.framework/${SDK_Name}" "i386"
    fi
}

#copy imlib
IMLIB_PATH="../ios-imsdk/imlib"
if [ -d "$IMLIB_PATH" ]; then
    echo "sealtalk build: copy imlib"
    SEALTALK_IMLIB_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongIMLib/"
    if [ ! -d $SEALTALK_IMLIB_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_IMLIB_FRAMEWORKER_PATH
    fi
    copy_sdk $IMLIB_PATH $SEALTALK_IMLIB_FRAMEWORKER_PATH RongIMLib
fi

#copy imlibcore
IMLIB_PATH="../ios-imsdk/imlibcore"
if [ -d "$IMLIB_PATH" ]; then
    echo "sealtalk build: copy imlibcore"
    SEALTALK_IMLIB_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongIMLibCore/"
    if [ ! -d $SEALTALK_IMLIB_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_IMLIB_FRAMEWORKER_PATH
    fi
    copy_sdk ${IMLIB_PATH} $SEALTALK_IMLIB_FRAMEWORKER_PATH RongIMLibCore
fi

#copy chatroom
CHATROOM_PATH="../ios-imsdk/chatroom"
if [ -d ${CHATROOM_PATH}/bin ]; then
   echo "sealtalk build: copy chatroom"
   FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongChatRoom/"
   if [ ! -d $FRAMEWORKER_PATH ]; then
       mkdir -p $FRAMEWORKER_PATH
   fi
   copy_sdk ${CHATROOM_PATH} $FRAMEWORKER_PATH RongChatRoom
fi

#copy discussion
DISCUSSION_PATH="../ios-imsdk/discussion"
if [ -d ${DISCUSSION_PATH}/bin ]; then
   echo "sealtalk build: copy discussion"
   FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongDiscussion/"
   if [ ! -d $FRAMEWORKER_PATH ]; then
       mkdir -p $FRAMEWORKER_PATH
   fi
   copy_sdk ${DISCUSSION_PATH} $FRAMEWORKER_PATH RongDiscussion
fi

#copy realtimelocation
REALTIME_PATH="../ios-imsdk/location"
if [ -d ${REALTIME_PATH}/bin ]; then
   echo "sealtalk build: copy location"
   FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongLocation/"
   if [ ! -d $FRAMEWORKER_PATH ]; then
       mkdir -p $FRAMEWORKER_PATH
   fi
   copy_sdk ${REALTIME_PATH} $FRAMEWORKER_PATH RongLocation
fi

#copy publicservice
PUBLICSERVICE_PATH="../ios-imsdk/publicservice"
if [ -d ${PUBLICSERVICE_PATH}/bin ]; then
   echo "sealtalk build: copy publicservice"
   FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongPublicService/"
   if [ ! -d $FRAMEWORKER_PATH ]; then
       mkdir -p $FRAMEWORKER_PATH
   fi
   copy_sdk ${PUBLICSERVICE_PATH} $FRAMEWORKER_PATH RongPublicService
fi

#copy customerservice
CUSTOMERSERVICE_PATH="../ios-imsdk/customerservice"
if [ -d ${CUSTOMERSERVICE_PATH}/bin ]; then
   echo "sealtalk build: copy customerservice"
   FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongCustomerService/"
   if [ ! -d $FRAMEWORKER_PATH ]; then
       mkdir -p $FRAMEWORKER_PATH
   fi
   copy_sdk ${CUSTOMERSERVICE_PATH} $FRAMEWORKER_PATH RongCustomerService
fi

#copy imkit
IMKIT_PATH="../ios-imsdk/imkit"
if [ -d "$IMKIT_PATH" ]; then
    echo "sealtalk build: copy imkit"
    SEALTALK_IMKIT_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongIMKit/"
    if [ ! -d $SEALTALK_IMKIT_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_IMKIT_FRAMEWORKER_PATH
    fi
    copy_sdk ${IMKIT_PATH} $SEALTALK_IMKIT_FRAMEWORKER_PATH RongIMKit
fi

#copy contact
CONTACT_PATH="../ios-imsdk/contactcard"
if [ -d "$CONTACT_PATH" ]; then
    echo "sealtalk build: copy contact"
    SEALTALK_CONTACT_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongContactCard/"
    if [ ! -d $SEALTALK_CONTACT_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_CONTACT_FRAMEWORKER_PATH
    fi
    copy_sdk ${CONTACT_PATH} $SEALTALK_CONTACT_FRAMEWORKER_PATH RongContactCard
fi

#copy locationkit
LOCATIONKIT_PATH="../ios-imsdk/locationkit"
if [ -d "$LOCATIONKIT_PATH" ]; then
    echo "sealtalk build: copy locationkit"
    SEALTALK_LOCATIONKIT_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongLocationKit/"
    if [ ! -d $SEALTALK_LOCATIONKIT_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_LOCATIONKIT_FRAMEWORKER_PATH
    fi
    copy_sdk ${LOCATIONKIT_PATH} $SEALTALK_LOCATIONKIT_FRAMEWORKER_PATH RongLocationKit
fi

#copy sight
SIGHT_PATH="../ios-imsdk/sight"
if [ -d "$SIGHT_PATH" ]; then
    echo "sealtalk build: copy sight"
    SEALTALK_SIGHT_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongSight/"
    if [ ! -d $SEALTALK_SIGHT_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_SIGHT_FRAMEWORKER_PATH
    fi
    copy_sdk ${SIGHT_PATH} $SEALTALK_SIGHT_FRAMEWORKER_PATH RongSight
fi

#copy sticker
STICKER_PATH="../ios-imsdk/sticker"
if [ -d "$STICKER_PATH" ]; then
    echo "sealtalk build: copy sticker"
    SEALTALK_STICKER_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongSticker/"
    if [ ! -d $SEALTALK_STICKER_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_STICKER_FRAMEWORKER_PATH
    fi
    copy_sdk ${STICKER_PATH} $SEALTALK_STICKER_FRAMEWORKER_PATH RongSticker
fi



#copy ifly
IFLY_PATH="../ios-imsdk/ifly/bin"
if [ -d "$IFLY_PATH" ] && ! is_simulator_build; then
    echo "sealtalk build: copy ifly"
    SEALTALK_IFLY_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongiFlyKit/"
    if [ ! -d $SEALTALK_IFLY_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_IFLY_FRAMEWORKER_PATH
    fi
    cp -af ${IFLY_PATH}/* $SEALTALK_IFLY_FRAMEWORKER_PATH
    rm -rf "${SEALTALK_IFLY_FRAMEWORKER_PATH}/RongiFlyKit.framework"
    IFLY_FRAMEWORK="../ios-imsdk/ifly/bin_tmp/iphoneos-RongiFlyKit.framework"
    if [ ! -d "$IFLY_FRAMEWORK" ]; then
        echo "error: RongiFlyKit framework not found: $IFLY_FRAMEWORK" >&2
        exit 1
    fi
    cp -af "$IFLY_FRAMEWORK" "${SEALTALK_IFLY_FRAMEWORKER_PATH}/RongiFlyKit.framework"
    rm -rf $SEALTALK_IFLY_FRAMEWORKER_PATH/*.xcframework
fi

#copy RongCallKit
CALLKIT_PATH="../ios-rtcsdk/RongCallKit/bin"
if [ -d "$CALLKIT_PATH" ] && ! is_simulator_build; then
    echo "sealtalk build: copy callkit"
    SEALTALK_CALLKIT_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongCallKit/"
    if [ ! -d $SEALTALK_CALLKIT_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_CALLKIT_FRAMEWORKER_PATH
    fi
    cp -af ${CALLKIT_PATH}/* $SEALTALK_CALLKIT_FRAMEWORKER_PATH
    copy_frameworks_from_dir "../ios-rtcsdk/RongCallKit/bin_tmp/$(current_sdk_dir)" "$SEALTALK_CALLKIT_FRAMEWORKER_PATH"
    rm -rf $SEALTALK_CALLKIT_FRAMEWORKER_PATH/*.xcframework
    if [ "${Need_Extract_Arch}" = "true" ] && ! is_simulator_build; then
        strip_arch_if_present "${SEALTALK_CALLKIT_FRAMEWORKER_PATH}/RongCallKit.framework/RongCallKit" "x86_64"
    fi
fi

#copy RongCallLib
CALLLIB_PATH="../ios-rtcsdk/RongCallLib/bin"
if [ -d "$CALLLIB_PATH" ] && ! is_simulator_build; then
    echo "sealtalk build: copy callLib"
    SEALTALK_CALLLIB_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongCallLib/"
    if [ ! -d $SEALTALK_CALLLIB_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_CALLLIB_FRAMEWORKER_PATH
    fi
    
    cp -af ${CALLLIB_PATH}/* $SEALTALK_CALLLIB_FRAMEWORKER_PATH
    copy_frameworks_from_dir "../ios-rtcsdk/RongCallLib/bin_tmp/$(current_sdk_dir)" "$SEALTALK_CALLLIB_FRAMEWORKER_PATH"
    rm -rf $SEALTALK_CALLLIB_FRAMEWORKER_PATH/*.xcframework
    if [ "${Need_Extract_Arch}" = "true" ] && ! is_simulator_build; then
        strip_arch_if_present "${SEALTALK_CALLLIB_FRAMEWORKER_PATH}/RongCallLib.framework/RongCallLib" "x86_64"
    fi
fi

#copy RongRTCLib
RTCLIB_PATH="../ios-rtcsdk/RongRTCLib/bin"
if [ -d "$RTCLIB_PATH" ] && ! is_simulator_build; then
    echo "sealtalk build: copy rtclib"
    SEALTALK_RTCLIB_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongRTCLib/"
    if [ ! -d $SEALTALK_RTCLIB_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_RTCLIB_FRAMEWORKER_PATH
    fi
    cp -af ${RTCLIB_PATH}/* $SEALTALK_RTCLIB_FRAMEWORKER_PATH
    copy_frameworks_from_dir "../ios-rtcsdk/RongRTCLib/bin_tmp/$(current_sdk_dir)" "$SEALTALK_RTCLIB_FRAMEWORKER_PATH"
    rm -rf $SEALTALK_RTCLIB_FRAMEWORKER_PATH/*.xcframework
    if [ "${Need_Extract_Arch}" = "true" ] && ! is_simulator_build; then
        strip_arch_if_present "${SEALTALK_RTCLIB_FRAMEWORKER_PATH}/RongRTCLib.framework/RongRTCLib" "x86_64"
    fi
fi


#copy RongTranslation
TRANSLATION_PATH="../ios-imsdk/translation"
if [ -d "$TRANSLATION_PATH" ]; then
    echo "sealtalk build: copy translation"
    SEALTALK_TRANSLATION_FRAMEWORKER_PATH="${SEALTALK_FRAMEWORKER_PATH}/RongTranslation/"
    if [ ! -d $SEALTALK_TRANSLATION_FRAMEWORKER_PATH ]; then
        mkdir -p $SEALTALK_TRANSLATION_FRAMEWORKER_PATH
    fi
    copy_sdk ${TRANSLATION_PATH} $SEALTALK_TRANSLATION_FRAMEWORKER_PATH RongTranslation
fi
