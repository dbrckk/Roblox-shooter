-- Atomic state for one party size. Never expose a reservation code to clients.
local Exchange={}
local function disjoint(a,b)
    if a.job == b.job or #a.ids ~= #b.ids then return false end
    for _,id in ipairs(a.ids) do if table.find(b.ids,id) then return false end end
    return true
end
function Exchange.step(old,job,tickets,now)
    local board=old or {}
    local mine={}
    for _,ticket in ipairs(tickets) do mine[ticket.key]=ticket end
    for key,row in pairs(board) do
        if row.expires<=now or (row.job==job and not mine[key] and not row.code) then board[key]=nil end
    end
    local count=0
    for key,row in pairs(board) do
        count+=1
        if not row.code and row.peer and (not board[row.peer] or board[row.peer].peer~=key) then
            row.peer,row.ready,row.offer,row.lead=nil,nil,nil,nil
        end
    end
    for _,ticket in ipairs(tickets) do
        local key=ticket.key
        local row=board[key]
        if not row and count<48 then
            row={job=job,ids=ticket.ids,since=now,expires=now+15}
            board[key]=row
            count+=1
        end
        if not row or row.job~=job then continue end
        if row.peer then
            row.ready=true
            -- Only the other server can accept a proposed room. A withdrawn
            -- ticket is removed above before this confirmation can happen.
            local leader=board[row.peer]
            if not row.lead and row.offer and not row.code and leader and leader.lead
                and leader.offer==row.offer and leader.peer==key then
                row.code,leader.code=row.offer,row.offer
                row.expires,leader.expires=now+18,now+18
            end
        else
            row.expires=now+15
            local best
            for other,candidate in pairs(board) do
                if not candidate.peer and disjoint(row,candidate)
                    and (not best or candidate.since<board[best].since) then best=other end
            end
            if best then
                local rival=board[best]
                row.peer,rival.peer=best,key
                row.lead,row.ready=true,true
                row.expires,rival.expires=now+24,now+24
            end
        end
    end
    return board
end
function Exchange.roster(board,key,now)
    local row=board and board[key]
    local other=row and board[row.peer]
    if not other or other.peer~=key or not row.lead or not row.ready or not other.ready
        or row.offer or row.code or row.expires<=now or other.expires<=now then return nil end
    local ids={}
    for i,id in ipairs(row.ids) do
        table.insert(ids,other.ids[i])
        table.insert(ids,id)
    end
    return ids
end
return Exchange
