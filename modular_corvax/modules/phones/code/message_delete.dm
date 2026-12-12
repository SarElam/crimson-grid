// CORVAX - Deleting text messages: one message, or a whole conversation. Only from this phone, the other side keeps its copy.

/obj/item/smartphone/ui_act(action, params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	switch(action)
		if("delete_message")
			var/datum/phone_conversation/conversation = get_conversation(params["contact_number"])
			var/index = text2num(params["index"])
			if(!conversation || !isnum(index) || index < 1 || index > length(conversation.messages))
				return TRUE
			var/datum/phone_message/message = conversation.messages[index]
			// The list may have shifted since the window drew it (a new message, old ones trimmed)
			if(message.message_text != params["text"])
				return TRUE
			conversation.messages.Cut(index, index + 1)
			qdel(message)
			return TRUE

		if("delete_conversation")
			var/datum/phone_conversation/conversation = get_conversation(params["contact_number"])
			if(!conversation)
				return TRUE
			conversations -= conversation
			QDEL_LIST(conversation.messages)
			if(current_viewed_conversation == conversation.contact_number)
				current_viewed_conversation = null
			return TRUE
