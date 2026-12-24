extends SceneTree
const Entry = preload("res://lan_duel.tscn")
const Wrapper = preload("res://qa_loopback_entry.gd")
const URL := "ws://127.0.0.1:8765/duel"
func _initialize():
    call_deferred("_run")
func wait_for(pred: Callable, cap: float = 12.0) -> bool:
    var until := Time.get_ticks_msec() + int(cap * 1000)
    while not pred.call():
        if Time.get_ticks_msec() >= until: return false
        await create_timer(.05).timeout
    return true
func failed(msg: String):
    push_error("QA FAIL " + msg)
    quit(1)
func silence(node: Node) -> void:
    if node is AudioStreamPlayer:
        node.stop()
        node.stream = null
    for child in node.get_children(): silence(child)
func _run():
    if not OS.has_feature("online_duel_preview"):
        failed("missing exported online feature"); return
    var width := 360
    var height := 640
    if OS.get_cmdline_user_args().has("wide"):
        width = 844
        height = 390
    root.size=Vector2i(width,height)
    for rules in [0,1]:
        var h = Entry.instantiate()
        var g = Entry.instantiate()
        h.set_script(Wrapper)
        g.set_script(Wrapper)
        h.relay_url=URL
        g.relay_url=URL
        root.add_child(h)
        root.add_child(g)
        h.find_child("DuelRules",true,false).select(rules)
        h.find_child("HostLanDuel",true,false).pressed.emit()
        if not await wait_for(func():return h.transport.state=="waiting"):
            failed("Create code " + h.transport.state + " / " + h.status.text);return
        var prefix := "VW2-" if rules==0 else "VWC1-"
        var code_before: String = h.local_code.text
        var proof_before: String = h.transport._ticket
        if not code_before.to_upper().begins_with(prefix):
            failed("wrong generated code type"); return
        h.find_child("CopyInvite",true,false).pressed.emit()
        # Real Godot lifecycle notification; no simulated second transport.
        h.transport.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
        if h.transport.state!="reconnecting" or not h.local_code.visible or h.local_code.text!=code_before or not h.find_child("HostLanDuel",true,false).disabled:
            failed("host lost visible invite at pause or can create duplicate");return
        await create_timer(.4).timeout
        if rules==1:
            # Exercise returning to the original unpaired lobby first,
            # immediately followed by another app switch.
            h.transport.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
            if not await wait_for(func():return h.transport.state=="waiting"):
                failed("host could not reopen original lobby");return
            if h.local_code.text!=code_before or h.transport._ticket==proof_before:
                failed("room changed or ticket did not rotate");return
            h.transport.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
            await create_timer(.3).timeout
        # Desktop headless has no actual Android clipboard backend; feed the
        # exact paste handler with the code copied before backgrounding.
        g._paste_from_text("Code: " + code_before)
        var j: Button = g.find_child("JoinLanDuel",true,false)
        if j.disabled:
            failed("Join disabled after paste");return
        j.pressed.emit()
        if not await wait_for(func():return g.transport.state=="awaiting_host"):
            failed("guest not queued while host suspended: " + g.transport.state + " / " + g.status.text);return
        if is_instance_valid(g.match_node) or is_instance_valid(h.match_node) or not j.disabled:
            failed("board started before host returned or duplicate actions enabled");return
        if not h.local_code.visible or h.local_code.text!=code_before:
            failed("invite changed while guest queued");return
        h.transport.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
        if not await wait_for(func():return is_instance_valid(g.match_node) and g.match_node.started and is_instance_valid(h.match_node) and h.match_node.started):
            failed("rejoining and loading actual board %s %s" % [h.transport.state,g.transport.state]);return
        var desired := "PREP" if rules==0 else "ATTACK"
        if not await wait_for(func():return h.board.phase == desired and g.board.phase == desired,4.0):
            failed("both boards must agree on mode: expected %s, host %s, guest %s" % [desired,h.board.phase,g.board.phase]);return
        print("PASS candidate ",prefix," ",width,"x",height," copy -> Android pause -> guest waits -> resume same code -> actual ",desired," board")
        h.transport.request_leave()
        if not await wait_for(func():return g.transport.state=="disconnected"):
            failed("explicit leave did not close guest");return
        await create_timer(.3).timeout
        silence(h);silence(g)
        h.queue_free();g.queue_free()
        await process_frame
        await process_frame
    quit()
