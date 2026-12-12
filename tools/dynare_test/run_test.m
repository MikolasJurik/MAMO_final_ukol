% Test instalace Dynare a vypocet momentu testovaciho modelu (Osoba 2).
% Spusteni: v MATLABu prejdi do slozky tools/dynare_test a napis  run_test

clear; close all;
dynare test_install_cgg99 noclearall

fprintf('\nDynare verze: %s\n', dynare_version());

% oo_.var a oo_.autocorr obsahuji promenne z var_list v poradi deklarace:
% interest, inflationq, outputgap. Preradime na outputgap, inflationq, interest.
ord   = [3 2 1];
names = {'outputgap', 'inflationq', 'interest'};
V   = oo_.var(ord, ord);
sd  = sqrt(diag(V));
C   = V ./ (sd * sd');
A1  = oo_.autocorr{1};
ac1 = diag(A1(ord, ord));

moment = [strcat({'SD '}, names), strcat({'Autokorelace '}, names, {' lag 1'}), ...
          {'Corr(outputgap, inflationq)', 'Corr(outputgap, interest)', 'Corr(inflationq, interest)'}]';
value  = [sd; ac1; C(1,2); C(1,3); C(2,3)];

T = table(moment, value);
writetable(T, 'test_model_moments.csv');
disp(T);
fprintf('\nHOTOVO: vysledky ulozeny do test_model_moments.csv\n');
