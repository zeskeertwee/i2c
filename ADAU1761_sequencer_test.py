import cocotb
from cocotb.triggers import RisingEdge, Timer
from cocotb.clock import Clock
from i2c_slave import simple_i2c_slave

async def nack_watchdog(dut):
    """Monitors the nack_error signal and fails the test if it goes high"""
    # Wait specifically for the error bit to flip
    await RisingEdge(dut.i2c_error)
    
    # If we get here, it means a NACK happened
    msg = "WATCHDOG: I2C NACK detected! The slave failed to acknowledge."
    dut._log.error(msg)
    assert False, msg

# Add this inside your test or as a separate task
async def contention_monitor(dut):
    while True:
        await RisingEdge(dut.clk)
        # If Master wants 1 (Z) but line is 0, someone is pulling it down
        if dut.i2c_top1.sda_out.value == 1 and dut.sda.value == 0:
            # Check if we are in the ACK phase (bit_cnt 0 is usually where this is okay)
            if dut.i2c_top1.state.value != 4: # 4 is GET_ACK
                dut._log.error(f"CONTENTION DETECTED at {cocotb.utils.get_sim_time('ns')}ns!")
                assert False

@cocotb.test()
async def test_full_init_sequence(dut):
    cocotb.start_soon(Clock(dut.clk, 10, units="ns").start())
    cocotb.start_soon(nack_watchdog(dut))
    cocotb.start_soon(contention_monitor(dut))
    cocotb.start_soon(simple_i2c_slave(dut.sda, dut.scl, dut._log))

    # Reset
    dut.reset.value = 1
    await Timer(100, units="ns")
    dut.reset.value = 0

    # Wait for the sequencer to reach the FINISHED state
    # This might take a while (15 regs * 4 bytes/reg * 9 bits/byte * clock_div)
    while dut.busy.value == 1:
        await RisingEdge(dut.clk)
        
    dut._log.info("Sequencer reached FINISHED state successfully.")