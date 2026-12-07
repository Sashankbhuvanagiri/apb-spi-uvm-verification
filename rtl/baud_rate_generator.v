`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:    01:13:31 05/21/2026 
// Design Name: 
// Module Name:    baud_rate_generator 
// Project Name: 
// Target Devices: 
// Tool versions: 
// Description: 
//
// Dependencies: 
//
// Revision: 
// Revision 0.01 - File Created
// Additional Comments: 
//
//////////////////////////////////////////////////////////////////////////////////
module Baud_rate_generator (
    
	 // Inputs
    input  wire        pclk, //input clock
    input  wire        preset_n, //Active low Reset 
    input  wire [1:0]  spi_mode_i, //Wait, stop, run mode
    input  wire        spiswai_i, //wait and stop mode
    input  wire [2:0]  sppr_i,      // Prescaler parameter 1
    input  wire [2:0]  spr_i,       // Prescaler parameter 2
    input  wire        cpol_i,      // Clock polarity
    input  wire        cpha_i,      // Clock phase
    input  wire        ss_i,        // Slave select status (active low)

    // Outputs
    output reg         sclk_o, // output clock
    output reg         miso_receive_sclk_o, //receive risisng edge (0,0)&(1,1)
    output reg         miso_receive_sclk0_o, //Receive falling edge (0,1)&(1,0)
    output reg         mosi_send_sclk_o, //Sending  rising edge (0,0)&(1,1)
    output reg         mosi_send_sclk0_o,  //Sending  falling edge (0,1)&(1,0)
    output wire  [11:0] BaudRateDivisor_o //Baud rate divisor - 12 bits
);
	
	wire pre_sclk; //Pre_Sclk reg signal
	wire [11:0]Baudratedivisor; //divisor
	reg [11:0] count; //count
	
	localparam spi_run = 2'b00 ,spi_wait =2'b01,spi_stop = 2'b10;
	 
	//Baudratedivisor calculation
	assign BaudRateDivisor_o = ((sppr_i+1)*(2**(spr_i+1)));
	assign Baudratedivisor = ((BaudRateDivisor_o/2)-1'b1);
	
	
	assign pre_sclk = cpol_i?1'b1:1'b0; //pre_sclk assignment
	
	
	always @(posedge pclk or negedge preset_n) begin //D flipflop
			
			if(~preset_n) begin //PReset_n is zero condition
				
				sclk_o<=pre_sclk;
				count<=12'b0;
				
				
				end
			
			/*this condition means that the counter only runs
				when the ss is low, and spi mode is in run or wait mode*/
			//baudrate generator only works in active spi transaction.
			
			else if((~ss_i) && (~spiswai_i) && 
						(spi_mode_i == spi_run || spi_mode_i == spi_wait)) //and enable is high and Preset_n is high
					
				begin
						
					if (count == Baudratedivisor) begin //one
					
					count<= 12'b0; //count becomes zero
					sclk_o<= ~sclk_o; //clock toggles
				
				end
		
					else begin //and enable is low and Preset_n is high
			
						count <= count+1'b1;  //increasing the count by 1
						sclk_o<= sclk_o; //clock remains same initial state
					
					end
				end
		
	end
	
	//MISO flags procedural block
	
	always @(posedge pclk or negedge preset_n) begin
	
		if(!preset_n) begin //PReset_n is low
				
				miso_receive_sclk_o<=1'b0; //both the signal are made zero
				miso_receive_sclk0_o<=1'b0;
			
			end
			
		else if ((~ss_i) && (cpha_i^cpol_i)) begin //PReset_n is high and and enable is high
		
			if(count == Baudratedivisor) begin
			
				miso_receive_sclk0_o <= sclk_o? 1'b1:1'b0; //sclk decides the output
			
			end
			
			else begin //PReset_n is high and and enable is high, 
								//but the count is not equal to divisor
				
				miso_receive_sclk0_o <=1'b0; //both the inputs to the sclk mux are zero.
				
				end
			end
			
			else if ((~ss_i) && (cpha_i ^~ cpol_i))begin //rising edge conditions
				if(count == Baudratedivisor) begin //toggle
			 
				miso_receive_sclk_o <= sclk_o? 1'b0:1'b1; //sclk decides the output
			
			end
			
				else begin //PReset_n is high and and enable is low.
				
				miso_receive_sclk_o <=1'b0;
				
				end
			
			end
		
		end
		
	//MOSI flags procedural block
	
	always @(posedge pclk or negedge preset_n) begin
	
		if(!preset_n) begin //PReset_n is low
				
				mosi_send_sclk_o<=1'b0; //both the signal are made zero
				mosi_send_sclk0_o<=1'b0;
			
			end
			
		else if(cpha_i^cpol_i) begin //PReset_n is high and and enable is high
		
			if(count == Baudratedivisor) begin
			
				mosi_send_sclk_o <= sclk_o? 1'b0:1'b1; //sclk decides the output
			
			end
			
			else begin //PReset_n is high and and enable is high, 
								//but the count is not equal to divisor
				
				mosi_send_sclk_o <=1'b0; //both the inputs to the sclk mux are zero.
				
				end
			end
			
			//PReset is high and and enable is low
			else begin
			
				if(count == Baudratedivisor) begin //toggle
			 
				mosi_send_sclk0_o <= sclk_o? 1'b1:1'b0; //sclk decides the output
			
			end
			
				else begin //PReset_n is high and and enable is low.
				
				mosi_send_sclk0_o <=1'b0;
				
				end
			
			end
		
		end
   
	
endmodule
