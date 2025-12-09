import SwiftUI

let boardSize = 4

let addRandomNumberOf = 2

let addRandomChance: Float = 0.9

enum Direction: CaseIterable {
    case up, down, left, right, none
}

let colorBoxArray: [String: Color] = [
    "2": Color("boxColor2"),
    "4": Color("boxColor4"),
    "8": Color("boxColor8"),
    "16":Color("boxColor16")
    
]

class BoardViewModel: ObservableObject {
    
    @Published var board: [Int?] = Array(repeating: nil, count: boardSize * boardSize)
    
    @Published var gameOver = false
    
    init(){
        
        addRandom()
    }
    
    func addRandom(){
        for _ in 0..<addRandomNumberOf{
            let nilIndexes = board.enumerated().filter { $0.element == nil }.compactMap { $0.offset }
            if !nilIndexes.isEmpty {
                let randomNubmer = Float.random(in: 0...1)
                board[nilIndexes.randomElement()!] = randomNubmer < addRandomChance ? 2 : 4
            }
        }
    }
    
    func margeLine(line: [Int?]) -> [Int?] {
        // 戻りの変数を宣言
        var newLine: [Int?] = []
        
        // nilではない要素を抜き出す
        var tempLine = line.compactMap { $0 }
        // var temp = line.compactMap { cell in
        //      return cell
        // }
        
        if tempLine.isEmpty {
            return Array(repeating: nil, count: boardSize)
        }
        
        // マージ処理
        for i in 0...tempLine.count - 1 {
            if tempLine.count > i + 1{
                if tempLine[i] == tempLine[i + 1]{
                    tempLine[i] = tempLine[i] * 2
                    tempLine.remove(at: i + 1)
                }
            }else{
                break
            }
        }
        
        
        // newLineにtempの要素を詰めて、
        newLine = newLine + tempLine
        // 要素数が4つになるようにnilで埋める
        while newLine.count < boardSize {
            newLine.append(nil)
        }
        return newLine
    }
    
    
    
    
    // 全体のマージ処理
    func boxMarge(direction: Direction) -> [Int?] {
        if direction == .none{
            return board
        }
        var newBoard: [Int?] = Array(repeating: nil, count: boardSize * boardSize)
        
        let reverse = direction == .right || direction == .down
        let vertical = direction == .down || direction == .up
        
        for i in 0..<boardSize{
            var line = board[i * boardSize..<i * boardSize + boardSize].map { $0 }
            if (vertical){
                for j in 0..<boardSize {
                    line[j] = board[i + j * boardSize]
                }
            }
            
            line = reverse ? line.reversed() : line
            var newLine = margeLine(line: line)
            newLine = reverse ? newLine.reversed() : newLine
            for j in 0..<boardSize {
                if (vertical){
                    newBoard[j * boardSize + i] = newLine[j]
                }else{
                    newBoard[i * boardSize + j] = newLine[j]
                }
            }
        }
        return newBoard
    }
    
    func gameCheck(direction: Direction) {
        var dontMoveCount = 0
        for i in Direction.allCases {
            let newBoard = boxMarge(direction: i)
            if (newBoard == board){
                dontMoveCount+=1
            }
        }
        if (dontMoveCount == Direction.allCases.count){
            gameOver = true
        } else {
            board = boxMarge(direction: direction)
            addRandom()
        }
    }
    
    func boardReset() {
        board = Array(repeating: nil, count: boardSize * boardSize)
        addRandom()
    }
    
    func backgroundColor(at row: Int, col: Int) -> Color {
        let index = row * boardSize + col
        if let value = board[index] {
            return colorBoxArray[String(value)] ?? Color(UIColor.secondarySystemBackground)
        } else {
            return Color(UIColor.secondarySystemBackground)
        }
    }
}


struct ContentView: View {
    
    @ObservedObject var viewModel = BoardViewModel()
    @FocusState private var focused: Bool
    @State private var key = ""
        
    
    var body: some View {
        ZStack {
            VStack {
                ForEach(0..<boardSize, id: \.self) { v in
                    HStack {
                        ForEach(0..<boardSize, id: \.self) { h in
                            Text("\(viewModel.board[v * boardSize + h] != nil ? "\(viewModel.board[v * boardSize + h]!)" : "" )")
                                .fontWeight(.bold)
                                .font(.system(size: 30))
                                .frame(width: 70, height: 70)
                                .background(viewModel.backgroundColor(at: v, col: h))
                                .cornerRadius(15)
                        }
                    }
                }
                Button("リセット", action: viewModel.boardReset)
                    .padding(10)
                
                if viewModel.gameOver {
                    Text("ゲームオーバー！")
                }
                
            }
            .padding(1)
            .gesture(
                DragGesture()
                    .onEnded { gesture in
                        let horizontalTranslation = gesture.translation.width
                        let verticalTranslation = gesture.translation.height
                        
                        var direction :Direction = .up
                        if abs(horizontalTranslation) > abs(verticalTranslation) {
                            // 水平方向のスワイプ
                            if horizontalTranslation > 0 {
                                direction = .right
                            } else {
                                direction = .left
                            }
                        } else {
                            if verticalTranslation > 0 {
                                direction = .down
                            } else {
                                direction = .up
                            }
                        }
                        Task { @MainActor in
                            viewModel.gameCheck(direction: direction)
                        }
                    }
            )
            .focusable()
            .focused($focused)
            .onKeyPress { KeyPress in
                var direction :Direction = .none
                switch(KeyPress.key){
                case .upArrow:
                    direction = .up
                    break
                case .downArrow:
                    direction = .down
                    break
                case .leftArrow:
                    direction = .left
                    break
                case .rightArrow:
                    direction = .right
                    break
                default:
                    break
                }
                Task { @MainActor in
                    viewModel.gameCheck(direction: direction)
                    print(viewModel.gameOver)
                }
                return .handled
            }
            .onAppear {
                focused = true
            }
       }
    }
}

#Preview {
    ContentView()
}
