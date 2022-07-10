suivi:
	lualatex --shell-escape martinus.tex

nomarge:
	lualatex --shell-escape martinussansmarges.tex

clean:
	rm *.aux *.log *.gaux gabc/*.glog gabc/*.gtex
