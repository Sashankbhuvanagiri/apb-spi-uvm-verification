`timescale 1ns / 1ps

module shift_register (
    // Inputs
    input pclk, //pclk
    input preset_n, //active low reset
    input ss_i, //slave select
    input send_data_i, //send data input
    input receive_data_i, //receive data from the slave select
    input lsbfe_i, //lsbfe from SPICR1
    input cpol_i, //cpol from SPICR1
    input cpha_i, //cpha from SPICR1
    input miso_receive_sclk_i, //miso receive rising
    input miso_receive_sclk0_i, //miso receive falling
    input mosi_send_sclk_i, //mosi send rising
    input mosi_send_sclk0_i, //mosi send falling
    input miso_i, //miso
    input [7:0] data_mosi_i,

    // Outputs
    output reg mosi_o,
    output [7:0]data_miso_o
);

    reg [7:0] temp_reg;
         reg mosi_reg;


    reg [4:0] count;
    reg [4:0] count1;
    reg [4:0] count2;
    reg [4:0] count3;

    assign data_miso_o = receive_data_i ? temp_reg : 8'b0;

    always @(posedge pclk or negedge preset_n) begin

                  if(!preset_n) begin //reset conditions
            count2 <= 5'd0;
            count3 <= 5'd0;
            count  <= 5'd0;
            count1 <= 5'd0;
                                mosi_reg <= 1'b0;
                temp_reg <= 8'b0;
                mosi_o <= 1'b0;
        end

                  else if(send_data_i) begin  //send_data is high, the data register is updated

                                temp_reg <= data_mosi_i;

                  end

                  else if (!ss_i) begin //slave select goes low

                                if(cpol_i^cpha_i) begin
                if(lsbfe_i) begin
                    if(count <= 5'd16) begin
                        if(miso_receive_sclk0_i) begin

                                                                         mosi_reg <= temp_reg[0];
                                                                         temp_reg <= {miso_i, temp_reg[7:1]};
                            count <= count + 1'b1;

                                                                end
                        else if(mosi_send_sclk_i) begin
                            mosi_o <= mosi_reg;
                            count <= count + 1'b1;
                        end
                    end
                end

                else begin
                    if(count1 <= 5'd16) begin
                        if(miso_receive_sclk0_i) begin

                                                                         mosi_reg <= temp_reg[7];
                                                                         temp_reg <= {temp_reg[6:0], miso_i};
                            count1 <= count1 + 1'b1;

                                                                end
                        else if(mosi_send_sclk_i) begin
                            mosi_o <= mosi_reg;
                            count1 <= count1 + 1'b1;
                        end
                    end
                end
            end


                                else begin

                                        if(lsbfe_i) begin

                                                if(count2 <= 5'd16) begin

                                                        if(miso_receive_sclk_i) begin

                                                                        mosi_reg <= temp_reg[0];
                                                                        temp_reg <= {miso_i, temp_reg[7:1]};
                            count2 <= count2 + 1'b1;

                                                                end

                                                                else if(mosi_send_sclk0_i) begin

                                                                        mosi_o <= mosi_reg;
                            count2 <= count2 + 1'b1;

                                                                end
                    end

                                         end

                                         else begin
                    if(count3 <= 5'd16) begin
                        if(miso_receive_sclk_i) begin

                                                                         mosi_reg <= temp_reg[7];
                            temp_reg <= {temp_reg[6:0], miso_i};
                            count3 <= count3 + 1'b1;

                        end
                        else if(mosi_send_sclk0_i) begin
                            mosi_o <= mosi_reg;
                            count3 <= count3 + 1'b1;
                        end
                    end

                end
            end

                  end //slave select else if end

         end //always end

endmodule
