(
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////server////////////////
s.options.memSize=8192*16;
s.options.numWireBufs = 64*16;
s.options.maxNodes = 1024*16;
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////interface////////////////
s.options.numOutputBusChannels=8;
//s.options.numInputBusChannels=2;
s.options.sampleRate = 44100;
//s.options.device= ("ASIO : ASIO4ALL t2");
//ServerOptions.inDevices
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////recording settings////////////////
//s.recChannels=2;
//s.recHeaderFormat="aiff"
//s.recSampleFormat="intemper6"
)

s.boot
s.scope;
s.meter;
s.freqscope;
/s.makeGui(w);


//////////////////////////////////////////////////////////////////////////////////////////////////////////δραμο///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
(
Buffer.freeAll;
(~n=1.neg;
~array=28.collect{var set;~n=~n+1; set=2.pow(~n/56); ((cos(pi/set) * cos(0.5pi/set))*(sin(pi/set) * cos(0.5pi/set))*(sin((0.5pi/set))))};
~bufferSize = 2048*4;
~signalSize = 1024*4);
(~nr=1.neg;
~arrayr=496.collect{var set;~nr=~nr+1; set=2.pow(~nr/992); ((cos(pi/set) * cos(0.5pi/set))*(sin(pi/set) * cos(0.5pi/set))*(sin((0.5pi/set))))};
~bufferSizer = 2048*8;
~signalSizer = 1024*8);

( ~wp= Buffer.alloc(s,~bufferSize);
{var signal, wt, ph=[0pi];
signal=Signal.sineFill(~signalSize,~array,ph);
wt = signal.asWavetable;
~wp.loadCollection(wt);
//signal.plot;
}.value;
);
( ~w= Buffer.alloc(s,~bufferSizer);
{var signal, wt, ph=[0pi];
signal=Signal.sineFill(~signalSizer,~arrayr,ph);
wt = signal.asWavetable;
~w.loadCollection(wt);
//signal.plot;
}.value;
);
)

(
SynthDef(\tech, {
arg pann=1, mix=0.1, m=2, limith=1, limitb=1, tempo=1, hat=8, attack=100, gain=1, dec=1;
var freqh, freqb, php=0, n, sigh=0, sigh1=0, sigb=0, sigb1=0, envh, envb;
var x, y, z, az, el, angle, mx, my, control, tx, ty, tz, group, hx, hy, hz;

n=m+1;
angle=LFSaw.kr(pann,mul:pi);
control = exp(Complex(0,1)*angle);

mx = control.real;
my = control.imag;
az = (mx*pi);
el = (my*0.5pi);

hx=(Complex(cos(az*m),cos(az*m)).rho * Complex(cos(el*n),cos(el*n)).rho);
hy=(Complex(sin(az*m),cos(az*m)).rho * Complex(cos(el*n),cos(el*n)).rho);
hz=(Complex(sin(el*n),sin(el*n)).rho);
group=(hx*hy*hz);

x = ((cos(az) * cos(el)));
y = ((sin(az) * cos(el)));
z = ((sin(el)));

tx = 2.pow((x * 992).round(1) / 992);
ty = 2.pow((y * 992).round(1) / 992);
tz = 2.pow((z * 992).round(1) / 992);
freqb = tempo*(1 + 2.sqrt);
freqh = hat*(1 + 2.sqrt)*tempo;

sigb = sigb + (Osc.ar(~wp.bufnum,freqb, phase:php, mul:1).fold2(limitb));
sigb1 = sigb1+ (Osc.ar(~wp.bufnum,freqb, phase:php +0.00001pi.rand2, mul:1).fold2(limitb));
sigh = sigh + (Osc.ar(~w.bufnum,freqh , phase:php, mul:0.5).fold2(limith));
sigh1 = sigh1+ (Osc.ar(~w.bufnum,freqh, phase:php+0.0001pi.rand2, mul:0.5).fold2(limith));

envh=EnvGen.ar(Env.perc((freqh.reciprocal / attack), freqh.reciprocal), gate: Trig.kr(Impulse.kr(freqh)), levelScale:gain);
envb=EnvGen.ar(Env.perc((freqb.reciprocal / attack), freqb.reciprocal / dec), gate: Trig.kr(Impulse.kr(freqb)), levelScale:gain);

Out.ar(0, LeakDC.ar(FreeVerb.ar(sigb.fold2(2.sqrt), (mix/2), hz.wrap(0,1), mul:limitb.sqrt.reciprocal), mul:envb));
Out.ar(1, LeakDC.ar(FreeVerb.ar(sigb1.fold2(2.sqrt), (mix/2), hz, mul:limitb.sqrt.reciprocal), mul:envb));
Out.ar(0, Pan2.ar(LeakDC.ar(FreeVerb.ar(sigh.fold2(2.sqrt), (mix/1), hx, mul:limith.sqrt.reciprocal), mul:envh), pos:x));
Out.ar(0, Pan2.ar(LeakDC.ar(FreeVerb.ar( sigh1.fold2(2.sqrt), (mix/1), hy, mul:limith.sqrt.reciprocal), mul:envh), pos:y));
}).add;
);

~run=Synth.new(\tech).register;
~run.set(\m,2);
~run.set(\pann,55);
~run.set(\hat,8);
~run.set(\attack,100)
~run.set(\dec,0.5)

//////////////////////////////////////////////////////////////midi
(MIDIClient.init;  MIDIIn.connect;
//MIDIFunc.trace(true);

(MIDIdef.cc(\knob0tempo, {|val, num, chan|
var tempo;
tempo = val.linlin(0, 127, 1/16, 8).round(1/16);
tempo.postln;
~run.set(\tempo,tempo)}, 0));

(MIDIdef.cc(\knob1gain, {|val, num, chan|
var gain;
gain = val.linlin(0, 127, 0.1,3.sqrt);
gain.postln;
~run.set(\gain,gain)}, 1));

(MIDIdef.cc(\knob2mix, {|val, num, chan|
var mix;
mix = val.linlin(0, 127, 0.001, 1);
mix.postln;
~run.set(\mix,mix)}, 2));

(MIDIdef.cc(\knob3limithat, {|val, num, chan|
var limit;
limit = val.linlin(0, 127, 0.01, 2.sqrt);
limit.postln;
~run.set(\limith,limit)}, 3));

(MIDIdef.cc(\knob4limitkick, {|val, num, chan|
var limit;
limit = val.linlin(0, 127, 0.01, 2.sqrt);
limit.postln;
~run.set(\limitb,limit)}, 4));
)

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////δρονο
/*(
(~n1=1.neg;
~array1=56.collect{var set;~n1=~n1+1; set=2.pow(~n1/56)};
~bufferSize1 = 2048*4;
~signalSize1 = 1024*4);
( ~w1= Buffer.alloc(s,~bufferSize1);
{var signal, wt, ph=[0pi];
signal=Signal.sineFill(~signalSize1,~array1,ph);
wt = signal.asWavetable;
~w1.loadCollection(wt);
//signal.plot;
}.value;
);
)

///////////////capacitance
(~gold = (2pi - (2pi / ((1 + 5.sqrt) / 2))); ~silver = (2pi - (2pi / ((1 + 2.sqrt)))));
~count=16; thisThread.randSeed = 1923; ~nth=0; ~nph=0;
~a=~count.collect{~nth=(~nth+(pi/~count)).wrap(0,0.5pi)}; ~b=~count.collect{~nph=(~nph+(0.5pi/~count)).wrap(0,0.5pi)};
~theta=~count.collect{|i| ~a.[i]}; ~phi=~count.collect{|i| ~b.[i]};*/

(
SynthDef(\wave, {
arg m=2, drive=0.7, mix=0.33, gain=0.1, pann_spread=55, fund=220, current=55, pann_field=2, az=pi.rand2;
var gl=(2pi - (2pi / ((1 + 5.sqrt) / 2)));
var si=(2pi - (2pi / ((1 + 2.sqrt))));
var el=0, ret=0, iter=18, return=0;
var x, y, z, angle, mx, my, control, amp, pann1, pann2;
var tx, ty, tz, hx, hy, hz, sig1, sig2, temper;
var out1 = NamedControl.kr(\out1, [0,1,2,3,4,5,6,7]);
var out2 = NamedControl.kr(\out2, [0,1,2,3,4,5,6,7].reverse);
var wrappedOut = { |busArray, signalArray|  [busArray, signalArray].flop.do { |pair| Out.ar(pair[0], pair[1])}};

n=LFSaw.kr(current,mul:31).round(1).asInteger;

iter.do{
az = (az+gl).wrap2(pi.neg,pi).wrap(0,0.5pi);
el = (el+si).wrap2(0.5pi.neg,0.5pi).wrap(0,0.5pi);

hx=(Complex(cos(az*m),cos(az*m)).rho * Complex(cos(el*n),cos(el*n)).rho);
hy=(Complex(sin(az*m),cos(az*m)).rho * Complex(cos(el*n),cos(el*n)).rho);
hz=(Complex(sin(el*n),sin(el*n)).rho);

x = ((cos(az) * cos(el)));  y = ((sin(az) * cos(el)));  z = ((sin(el)));

tx = 2.pow((x * 992).round(1) / 992);
ty = 2.pow((y * 992).round(1) / 992);
tz = 2.pow((z * 992).round(1) / 992);

temper=(tx*ty*tz);
amp=(temper.reciprocal * iter.reciprocal);
ret=(ret+1);

sig1=SinOsc.ar((fund*temper), (temper*pi), amp);
sig2=SinOsc.ar((fund*temper), (temper*pi)+0.5pi, amp);

pann1=SinOsc.ar((temper*pann_spread), (temper*pi), 1);
pann2=SinOsc.ar((temper*pann_spread), (temper*pi)+0.5pi, 1);

wrappedOut.value(out1, PanAz.ar(8,LeakDC.ar(FreeVerb.ar(sig1.fold2(drive), (mix*hx), hz), mul:gain), pos:pann1, width:pann_field));
wrappedOut.value(out2, PanAz.ar(8,LeakDC.ar(FreeVerb.ar(sig2.fold2(drive), (mix*hy), hz), mul:gain), pos:pann2, width:pann_field));
}
}).add;
);

~runs=Synth.new(\wave).register;

(
~runs.set(

	\m,0, \drive,1, \mix,0.01,

	\gain,1, \pann_spread,1, \fund,256,

	\current,0.1, \pann_field,2, \az,0.3pi.wrap2(pi.neg,pi),

	\out1, [0,1,2,3,4,5,6,7], \out2, [0,1,2,3,4,5,6,7].reverse)
	//\out1, (0..7).rotate(8.rand), \out2, (0..7).rotate(8.rand))
)





///////////////////////////////////////////////////////////////////////////////////////
/////////////////////////////////////////////////////runsetrecord
/////////////////////////////////////////////////////////////////////////////////////////////////////
(~runs=Synth.new(\wave).register;  ~run=Synth.new(\tech).register;  s.record)


























///////////////////////notes
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////tonal simplex////////////////
/*~ttheta=[1.57079633, -1.57079633,  1.57079633, -1.57079633,
  0.55357436,  2.58801829, -0.55357436, -2.58801829,
  0.00000000,  3.14159265,  0.00000000,  3.14159265];
~tphi=[1.01722197,  1.01722197, -1.01722197, -1.01722197,
  0.00000000,  0.00000000,  0.00000000,  0.00000000,
  0.55357436,  0.55357436, -0.55357436, -0.55357436];*/
///animatory modulation on tona array/// and abstract generative animation
/*//////////////////////////////////////////////randomset
(
~count=1024;
thisThread.randSeed = 1923;
~a=~count.collect{pi.rand2};
~b=~count.collect{0.5pi.rand2};
~theta=~count.collect{|i| ~a.[i]};
~phi=~count.collect{|i| ~b.[i]};
)*/
/*////////////////////icosahedron
(
~ttheta=[1.57079633, -1.57079633,  1.57079633, -1.57079633,
  0.55357436,  2.58801829, -0.55357436, -2.58801829,
  0.00000000,  3.14159265,  0.00000000,  3.14159265];
~tphi=[1.01722197,  1.01722197, -1.01722197, -1.01722197,
  0.00000000,  0.00000000,  0.00000000,  0.00000000,
  0.55357436,  0.55357436, -0.55357436, -0.55357436];
12.do{~tphi=~tphi++~tphi};
12.do{~ttheta=~ttheta++~ttheta};
)*/
/*
(~dvtn = 0.0001pi.rand2;
//~dvtn =0;
~ttheta=[45.degrad+~dvtn.rand2, 45.neg.degrad+~dvtn.rand2,
			135.degrad+~dvtn.rand2, 135.neg.degrad+~dvtn.rand2];
~tphi=[35.26439.degrad+~dvtn.rand2, 35.26439.neg.degrad+~dvtn.rand2,
		35.26439.neg.degrad+~dvtn.rand2, 35.26439.degrad+~dvtn.rand2];

8.do{~tphi=~tphi++~tphi};
8.do{~ttheta=~ttheta++~ttheta};
);
//~count=~ttheta.size;
///////scale seq
({
var n = 2048;
~idx = Array.fill(n, { |i|
((i / (n - 1)).linexp(0, 1, 1000, 1) - 1).round.asInteger
});
~idx1 = Array.fill(n, { |i|
((i / (n - 1)).linexp(0, 1, 2000, 1) - 1).round.asInteger
});
//~idx.postln;
}.defer;
);
1.wait;
~idx=~idx++~idx.reverse;
~idx1=~idx1++~idx1.reverse;
~s1=Pseq(~idx,inf).asStream;
~s2=Pseq(~idx1,inf).asStream;

//~scset = 256.collect{var n=1.neg; n=n+1};
//////////////////////////////////////////////////////////////////////////////////////////////////////////////////fusion cosmography animation
0.01.wait;
({
var data = [], window, view, plot0, graph, run=true, ssize=1000, indx=0, polytope=128, axis = 0,k=0;
var g=(2pi - (2pi / ((1 + 5.sqrt) / 2))), s=(2pi - (2pi / ((1 + 2.sqrt)))), cv_temp=992, radia=1, cx,cy,cz;
var theta, phi, az, el, x, y, z, space=0.5pi, mx, my, cth, cel, sth, sel, control, angle=0.5pi, t1,t2,t3,set,rset;
var sx1, sy1, sz1, s1=750, naz1, nel1, sx2, sy2, sz2, s2=1, naz2, nel2, coordinates=[],s0=(ssize/12),set1 ,set2;
var m1=k, n1=(k+1), m2=(k+2), n2=(k+3), m3=(k+3), n3=(k+4), sound_data;

////////////////////////
Routine({loop{
k=0;
m1=k;
n1=(k+0);
m2=(k+1);
n2=(k+1);
m3=(k+2);
n3=(k+2);
//////polytope
indx=0;
data=[];
coordinates=[];
~note_data=[];
polytope.do{
////////////////////////data return
//theta = ~theta.[indx];
//phi = ~phi.[indx];
theta = ~ttheta.[indx.wrap(0,127)];
phi = ~tphi.[indx.wrap(0,127)];
//////////////////////////////
az = theta;
el = phi;
//////////////////////////////////////////////////
//cth = ((m * cos(az)) + cos(m * az));
//cel = ((n * cos(el)) + cos(n * el));
//sth = ((m * sin(az)) + sin(m * az));
//sel = ((n * sin(el)) + sin(n * el));
////////////////////////
set = (((Complex(cos(az*m1),cos(az*m1)).rho * Complex(cos(el*n1),cos(el*n1)).rho)) +
		((Complex(sin(az*m1),cos(az*m1)).rho * Complex(cos(el*n1),cos(el*n1)).rho)) +
		(Complex(sin(el*n1),sin(el*n1)).rho))/2.sqrt;
////////////////////////
x = ((cos(az)*cos(el)) * set) * s0;
y = ((sin(az)*cos(el)) * set) * s0;
z = (sin(el)*set) * s0;
//x = ((cth *  cel) * set) * s0;
//y = ((sth *  cel) * set) * s0;
//z = (sel * set ) * s0;
//////////////////////////////////////////sat
naz1= (az + pi.rand2);
nel1= (el + 0.5pi.rand2);
set1 = (((Complex(cos(naz1*m2),cos(naz1*m2)).rho * Complex(cos(nel1*n2),cos(nel1*n2)).rho)) +
((Complex(sin(naz1*m2),cos(naz1*m2)).rho * Complex(cos(nel1*n2),cos(nel1*n2)).rho)) +
(Complex(sin(nel1*n2),sin(nel1*n2)).rho))/2.sqrt;
////////////////////////
sx1 = x + (cos(naz1)*cos(nel1)*s1*set1);
sy1 = y + (sin(naz1)*cos(nel1)*s1*set1);
sz1 = z + (sin(nel1)*s1*set1);
////////////////////////
naz2= (naz1 + pi.rand2);
nel2= (nel1 + 0.5pi.rand2);
set2 = (((Complex(cos(naz2*m3),cos(naz2*m3)).rho * Complex(cos(nel2*n3),cos(nel2*n3)).rho)) +
((Complex(sin(naz2*m3),cos(naz2*m3)).rho * Complex(cos(nel2*n3),cos(nel2*n3)).rho)) +
(Complex(sin(nel2*n3),sin(nel2*n3)).rho))/2.sqrt;
////////////////////////
////////////////////////
sx2 = sx1 + (cos(naz2)*cos(nel2)*s2*set2);
sy2 = sy1 + (sin(naz2)*cos(nel2)*s2*set2);
sz2 = sz1 + (sin(nel2)*s2*set2);
////////////////////////
indx = indx + 1;
/////////////////////////////////////////////////data clock set
data=data++[[sx2,sy2,sz2]];
~note_data=~note_data++[[sx2,sy2,sz2]];
};
s1 = ~s1.next;
s2 =	~s2.next;
//s1=(s1-1).wrap(100,750);
//s2=(s2-1).wrap(1,20);
s1=(s1+0.999.rand2);
s2=(s2+1.999.rand2);
coordinates=coordinates++data;
~scset=(~note_data.[polytope.rand] / 250).abs.round(1).asInteger;
~nx = (~note_data.[0] /1000);
~ny = (~note_data.[1] /1000);
~nz = (~note_data.[2] /1000);
//view.refresh;
(1/4).wait;
}}).play(AppClock);

////////////////////////window and plotter..
window = Window.new("plotnest1", Rect(40, 40, ssize, ssize)).front;
view = UserView.new(window, Rect(0, 0, ssize, ssize)).background_(Color.black);
plot0 = ScatterView3d(view, Rect(0, 0, ssize, ssize), coordinates, [ssize.neg, ssize].asSpec);
////////////////////////
plot0.drawMethod = \fillRect;
plot0.symbolColor = Color.white;
plot0.symbolSize = 2;
plot0.background = Color.black;
////////////////////////
Routine({loop{
{
plot0.data=coordinates.clip2(ssize/2.sqrt);
axis = axis + (pi/128);
plot0.rot(axis, axis, axis);
view.refresh;
}.defer;
(1/4).wait;
 }
}).play(AppClock);
////////////////////////
}.defer);*/