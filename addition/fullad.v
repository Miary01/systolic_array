module fullad(sum,c_out,a,b,c_in);
    input a,b,c_in;
    output sum,c_out;
    wire s1,c1,c2;
    xor(s1,a,b);
    xor(sum,s1,c_in);
    and(c2,c_in,s1);
    and(c1,a,b);
    or(c_out,c2,c1);
endmodule