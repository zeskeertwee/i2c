import cocotb
from cocotb.triggers import RisingEdge, FallingEdge
from cocotb.types import Logic

async def simple_i2c_slave(sda, scl, dut_log, target_addr=0x76):
    """A straightforward, linear I2C slave."""
    
    def get_bit(sig):
        # Treat Z (high-Z) and H (weak high) as logic 1 (pull-up resistor)
        return 1 if str(sig.value).lower() in ['1', 'h', 'z'] else 0

    while True:
        # 1. Wait for START (SDA goes low while SCL is high)
        await FallingEdge(sda)
        if get_bit(scl) != 1:
            continue
            
        dut_log.info("--- I2C START DETECTED ---")
        
        # 2. Read 8 bits (7-bit Address + 1-bit R/W)
        byte_in = 0
        for _ in range(8):
            await RisingEdge(scl)
            byte_in = (byte_in << 1) | get_bit(sda)
            
        addr = byte_in >> 1
        is_read = byte_in & 1
        dut_log.info(f"RX Address: 0x{addr:02X} | {'READ' if is_read else 'WRITE'}")
        
        if addr != target_addr:
            dut_log.info("Address mismatch. Ignoring until next START.")
            continue
            
        # 3. Address match -> Send ACK
        await RisingEdge(scl)
        sda.value = 0 # Pull SDA low to ACK
        dut_log.info("Address matched. Sent ACK.")
        await FallingEdge(scl)
        sda.value = Logic("Z")
        
        for _ in range(3):
            # Handle Write (Master -> Slave)
            data = 0
            for _ in range(8):
                await RisingEdge(scl)
                data = (data << 1) | get_bit(sda)
                
            # ONLY print the written byte
            dut_log.info(f"write: 0x{data:02X}")
            
            # ACK Data
            await RisingEdge(scl)
            sda.value = 0 # Pull SDA low to ACK
            await FallingEdge(scl)
            sda.value = Logic("Z")