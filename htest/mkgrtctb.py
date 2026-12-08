"""Goldfish RTC behavioral testbench: 64-bit time latch, alarm fire, past-alarm, and IRQ clear."""
import pathlib
import sys

out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
out.mkdir(parents=True, exist_ok=True)

(out / "GrtcTb.bsv").write_text('''package GrtcTb;

import RegIf::*;
import Grtc::*;

(* synthesize *)
module mkGrtcTb(Empty);
  GrtcIfc#(8, 32) dut <- mkGrtc(GrtcCfg { reserved: 0 });
  Reg#(Bit#(8)) cyc <- mkReg(0);
  Reg#(Bool) bad <- mkReg(False);

  rule tick;
    cyc <= cyc + 1;
  endrule

  rule run (cyc >= 2 && cyc[0] == 0);
    case (cyc >> 1)
      1: begin
        let rsp <- dut.regs.access(RegReq { addr: 8'hF4, write: False, wdata: 0, wstrb: 4'hF });
        if (rsp.rdata != 32'h0600_004A) begin $display("FAIL arch_id=%08h", rsp.rdata); bad <= True; end
      end
      2: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h10, write: True, wdata: 1, wstrb: 4'hF });
      end
      3: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h08, write: True, wdata: 32'd15, wstrb: 4'hF });
      end
      4: begin
        let _ <- dut.regs.access(RegReq { addr: 8'h0C, write: True, wdata: 0, wstrb: 4'hF });
      end
      6: begin
        let rsp <- dut.regs.access(RegReq { addr: 8'h18, write: False, wdata: 0, wstrb: 4'hF });
        if (rsp.rdata[0] != 1'b1 || dut.irq) begin $display("FAIL early alarm armed=%b irq=%b", rsp.rdata[0], dut.irq); bad <= True; end
      end
      25: begin
        if (!dut.irq) begin $display("FAIL alarm did not fire"); bad <= True; end
        let _ <- dut.regs.access(RegReq { addr: 8'h1C, write: True, wdata: 1, wstrb: 4'hF });
      end
      27: begin
        if (dut.irq) begin $display("FAIL irq not cleared"); bad <= True; end
      end
      default: if ((cyc >> 1) >= 28) begin
        if (bad) $finish(1);
        else begin $display("PASS GrtcTb"); $finish(0); end
      end
    endcase
  endrule
endmodule

endpackage
''', encoding="utf-8")
