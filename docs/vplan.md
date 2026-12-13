# UVM plan

| Feature | Test | Checker | Coverage
|---|---|---|---|
|len 1..4 clean | send all lens back-to-back | scoreboard txn_data/len match, pkt_error==0 | len bins 1,2,3,4
|mid-packet CRC fail | corrupt middle flit once | exactly 1 txn out correct, 1 replay burst | corrupt_pos: first/mid/last
|duplicate NACK | corrupt 1 flit with RET_LAT>replay start | replay_ptr/end held, storm counted | nack_during_replay
|backpressure | deframer stall 6c with 12 in FIFO | no drop, stall via credit_grant only | fifo_full hit, credit==0 hit
|wrap | force seq_next=254 len=3 | correct replay [255,0], no alias | wrap bin
|storm->retrain | corrupt same seq 5x | ACTIVE->RETRAIN hold, resume same seq | storm, retrain_entry