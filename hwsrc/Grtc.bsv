package Grtc;

import RegIf::*;
import GrtcRegs::*;

typedef struct {
  Bit#(1) reserved;
} GrtcCfg;

interface GrtcIfc#(numeric type aw, numeric type dw);
  interface RegIf#(aw, dw) regs;
  (* always_ready *) method Bool irq;
endinterface

module mkGrtc#(GrtcCfg cfg)(GrtcIfc#(aw, dw))
    provisos (Mul#(TDiv#(dw, 8), 8, dw), Add#(_a, 8, aw), Add#(_w0, 1, dw), Add#(_w1, 32, dw));

  GrtcRegsIfc#(aw, dw) r <- mkGrtcRegs;

  Reg#(Bit#(64)) cnt[2]    <- mkCReg(2, 0);
  Reg#(Bit#(32)) latch[2]  <- mkCReg(2, 0);
  Reg#(Bool)     armedR    <- mkReg(False);
  Reg#(Bool)     irqPendR  <- mkReg(False);
  Reg#(Bit#(32)) almLo[2]  <- mkCReg(2, 0);
  Reg#(Bit#(32)) almHi[2]  <- mkCReg(2, 0);
  Reg#(Bool)     armReq[2] <- mkCReg(2, False);
  Reg#(Bool)     disarm[2] <- mkCReg(2, False);
  Reg#(Bool)     clrIrq[2] <- mkCReg(2, False);

  rule tick_and_alarm;
    r.arch_id_in(32'h0600_004A);
    r.cap_in(32'h0000_0001);
    r.version_in(32'h0001_0000);
    r.time_low_in(cnt[0][31:0]);
    r.time_high_in(latch[0]);
    r.alarm_status_armed_in(pack(armedR));

    cnt[0] <= cnt[0] + 1;
    Bit#(64) cmp = { almHi[0], almLo[0] };
    Bool nextArmed = armedR;
    Bool nextIrq   = irqPendR;

    if (disarm[0]) begin
      nextArmed = False;
      disarm[0] <= False;
    end else if (armReq[0]) begin
      armReq[0] <= False;
      if (cnt[0] >= cmp) begin
        nextArmed = False;
        nextIrq   = True;
      end else begin
        nextArmed = True;
      end
    end else if (armedR && cnt[0] >= cmp) begin
      nextArmed = False;
      nextIrq   = True;
    end
    if (clrIrq[0]) begin
      nextIrq = False;
      clrIrq[0] <= False;
    end
    armedR   <= nextArmed;
    irqPendR <= nextIrq;
  endrule

  interface RegIf regs;
    method ActionValue#(RegRsp#(dw)) access(RegReq#(aw, dw) req);
      Bit#(8) a = truncate(req.addr);
      if (!req.write && a == 8'h00) latch[1] <= cnt[1][63:32];
      if (req.write && a == 8'h08) almLo[1] <= truncate(req.wdata);
      if (req.write && a == 8'h0C) begin almHi[1] <= truncate(req.wdata); armReq[1] <= True; end
      if (req.write && a == 8'h14) disarm[1] <= True;
      if (req.write && a == 8'h1C) clrIrq[1] <= True;
      let rsp <- r.regs.access(req);
      return rsp;
    endmethod
  endinterface

  method Bool irq = irqPendR && (r.irq_enabled_en == 1'b1);
endmodule

endpackage
